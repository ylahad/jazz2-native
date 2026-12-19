#!/usr/bin/env bash
# Builds a universal (Apple Silicon + Intel) macOS app bundle and DMG.
#
# The engine's CMake accepts one architecture per build, so this script builds the bundle twice through the usual
# CPack "Bundle" generator, merges every Mach-O file of the two bundles with `lipo`, and packs the result into a DMG.
#
# Usage:   Utilities/macOS/build-universal.sh [output-directory]
# Options (environment variables):
#   RHI=Metal|OpenGL          Rendering backend (default: Metal)
#   BACKEND=SDL2|GLFW         Window backend (default: SDL2, Metal requires SDL2)
#   WITH_VORBIS=ON|OFF        Ogg Vorbis support. Both slices must match, upstream CI builds arm64 without it (default: OFF)
#   DEPLOYMENT_TARGET=12.6    Oldest supported macOS (default: 12.6, what the prebuilt frameworks require)
#   SIGN_IDENTITY="Developer ID Application: Name (TEAMID)"
#                             If set, the bundle and the DMG are signed, see sign-and-notarize.sh
#   NOTARY_PROFILE=name       If set together with SIGN_IDENTITY, the DMG is also notarized and stapled
set -euo pipefail

if [[ "$(uname -s)" != "Darwin" ]]; then
	echo "This script has to run on macOS (it uses lipo, hdiutil and codesign)." >&2
	exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
OUT="$(mkdir -p "${1:-$ROOT/_macos}" && cd "${1:-$ROOT/_macos}" && pwd)"
RHI="${RHI:-Metal}"
BACKEND="${BACKEND:-SDL2}"
WITH_VORBIS="${WITH_VORBIS:-OFF}"
DEPLOYMENT_TARGET="${DEPLOYMENT_TARGET:-12.6}"
JOBS="$(sysctl -n hw.ncpu)"

for tool in cmake lipo hdiutil ditto file; do
	command -v "$tool" >/dev/null || { echo "Missing tool: $tool (install Xcode Command Line Tools and CMake)" >&2; exit 1; }
done

build_arch() {
	local arch="$1"
	local dir="$OUT/build-$arch"
	echo "==> Building $arch ($BACKEND, $RHI)"
	cmake -S "$ROOT" -B "$dir" \
		-D CMAKE_BUILD_TYPE=Release \
		-D CMAKE_OSX_ARCHITECTURES="$arch" \
		-D CMAKE_OSX_DEPLOYMENT_TARGET="$DEPLOYMENT_TARGET" \
		-D NCINE_PREFERRED_BACKEND="$BACKEND" \
		-D NCINE_PREFERRED_RHI="$RHI" \
		-D NCINE_WITH_VORBIS="$WITH_VORBIS" \
		-D NCINE_STRIP_BINARIES=ON \
		-D NCINE_MACOS_NATIVE_BUNDLE=ON
	cmake --build "$dir" --parallel "$JOBS"
	(cd "$dir" && cpack -G Bundle)

	# Take the bundle CPack staged before packing it into its DMG. Mounting that DMG isn't reliable on build
	# machines (hdiutil cancels the attach there), and the staged copy is the very same bundle.
	local app
	app="$(find "$dir/_CPack_Packages" -maxdepth 5 -type d -name '*.app' -print -quit)"
	if [[ -z "$app" ]]; then
		echo "CPack didn't stage an app bundle in $dir/_CPack_Packages" >&2
		exit 1
	fi
	rm -rf "${OUT:?}/${arch:?}"
	mkdir -p "$OUT/$arch"
	ditto "$app" "$OUT/$arch/$(basename "$app")"
}

build_arch arm64
build_arch x86_64

APP_NAME="$(basename "$OUT"/arm64/*.app)"
ARM_APP="$OUT/arm64/$APP_NAME"
X86_APP="$OUT/x86_64/$APP_NAME"
UNI_APP="$OUT/universal/$APP_NAME"

echo "==> Merging into a universal bundle"
rm -rf "${OUT:?}/universal"
mkdir -p "$OUT/universal"
ditto "$ARM_APP" "$UNI_APP"

merged=0
while IFS= read -r -d '' armFile; do
	rel="${armFile#"$ARM_APP"/}"
	x86File="$X86_APP/$rel"
	if [[ -f "$x86File" && ! -L "$armFile" && "$(file -b "$armFile")" == *Mach-O* ]]; then
		lipo -create "$armFile" "$x86File" -output "$UNI_APP/$rel"
		merged=$((merged + 1))
	fi
done < <(find "$ARM_APP" -type f -print0)

# Files only the Intel build has (e.g. a framework the arm64 build doesn't link) are copied as they are
while IFS= read -r -d '' x86File; do
	rel="${x86File#"$X86_APP"/}"
	if [[ ! -e "$UNI_APP/$rel" ]]; then
		mkdir -p "$(dirname "$UNI_APP/$rel")"
		cp -a "$x86File" "$UNI_APP/$rel"
		echo "    x86_64 only: $rel"
	fi
done < <(find "$X86_APP" -type f -print0)

echo "    $merged Mach-O files merged"
EXE_NAME="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$UNI_APP/Contents/Info.plist" 2>/dev/null || true)"
EXE="$UNI_APP/Contents/MacOS/$EXE_NAME"
if [[ -z "$EXE_NAME" || ! -f "$EXE" ]]; then
	echo "CFBundleExecutable \"$EXE_NAME\" doesn't name a file in Contents/MacOS:" >&2
	ls -la "$UNI_APP/Contents/MacOS" >&2
	exit 1
fi
echo "    Executable: $EXE_NAME ($(lipo -archs "$EXE"))"

if [[ -n "${SIGN_IDENTITY:-}" ]]; then
	"$SCRIPT_DIR/sign-and-notarize.sh" app "$UNI_APP"
fi

echo "==> Creating DMG"
DMG="$OUT/Jazz2-macOS-universal.dmg"
STAGE="$OUT/dmg-stage"
rm -rf "$STAGE" "$DMG"
mkdir -p "$STAGE"
ditto "$UNI_APP" "$STAGE/$APP_NAME"
ln -s /Applications "$STAGE/Applications"
cp "$ROOT/Docs/macOS/README.md" "$STAGE/Read Me.md" 2>/dev/null || true
hdiutil create -volname "${APP_NAME%.app}" -srcfolder "$STAGE" -fs HFS+ -format UDZO -ov "$DMG" >/dev/null
rm -rf "$STAGE"

if [[ -n "${SIGN_IDENTITY:-}" ]]; then
	"$SCRIPT_DIR/sign-and-notarize.sh" dmg "$DMG"
fi

echo "==> Done: $DMG"
