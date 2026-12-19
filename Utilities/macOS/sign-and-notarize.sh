#!/usr/bin/env bash
# Signs the app bundle with the hardened runtime, or signs, notarizes and staples a DMG.
#
# Usage:   Utilities/macOS/sign-and-notarize.sh app <path/to/App.app>
#          Utilities/macOS/sign-and-notarize.sh dmg <path/to/Image.dmg>
# Requires:
#   SIGN_IDENTITY="Developer ID Application: Name (TEAMID)"   (see `security find-identity -v -p codesigning`)
#   NOTARY_PROFILE=name   for `dmg`, a keychain profile created once with:
#       xcrun notarytool store-credentials <name> --apple-id <id> --team-id <TEAMID>
#   No password or key is ever passed to this script, notarytool reads it from the keychain.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENTITLEMENTS="$SCRIPT_DIR/Jazz2.entitlements"
MODE="${1:-}"
TARGET="${2:-}"

[[ -n "${SIGN_IDENTITY:-}" ]] || { echo "SIGN_IDENTITY is not set" >&2; exit 1; }
[[ -e "$TARGET" ]] || { echo "Usage: $0 app|dmg <path>" >&2; exit 1; }

sign() {
	codesign --force --timestamp --options runtime --sign "$SIGN_IDENTITY" "$@"
}

case "$MODE" in
	app)
		echo "==> Signing $(basename "$TARGET")"
		# Inside out: nested code first, the bundle itself last (codesign --deep is deprecated for signing)
		if [[ -d "$TARGET/Contents/Frameworks" ]]; then
			find "$TARGET/Contents/Frameworks" -depth -name '*.framework' -print0 | while IFS= read -r -d '' fw; do
				sign "$fw"
			done
			find "$TARGET/Contents/Frameworks" -type f \( -name '*.dylib' -o -name '*.so' \) -print0 | while IFS= read -r -d '' lib; do
				sign "$lib"
			done
		fi
		sign --entitlements "$ENTITLEMENTS" "$TARGET"
		codesign --verify --deep --strict --verbose=2 "$TARGET"
		spctl --assess --type execute --verbose "$TARGET" || echo "    (Gatekeeper rejects it until the DMG is notarized, that is expected)"
		;;
	dmg)
		echo "==> Signing $(basename "$TARGET")"
		codesign --force --timestamp --sign "$SIGN_IDENTITY" "$TARGET"
		if [[ -n "${NOTARY_PROFILE:-}" ]]; then
			echo "==> Notarizing (this usually takes a few minutes)"
			xcrun notarytool submit "$TARGET" --keychain-profile "$NOTARY_PROFILE" --wait
			xcrun stapler staple "$TARGET"
			xcrun stapler validate "$TARGET"
			spctl --assess --type open --context context:primary-signature --verbose "$TARGET"
		else
			echo "    NOTARY_PROFILE is not set, the DMG is signed but not notarized"
		fi
		;;
	*)
		echo "Usage: $0 app|dmg <path>" >&2
		exit 1
		;;
esac
