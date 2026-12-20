#!/usr/bin/env bash
# Runs the movement trajectory probe (see ../README.md) on macOS at a chosen frame rate, and compares the result
# against the committed 60 FPS engine traces in ../Results/engine.
#
# It needs your own original Jazz Jackrabbit 2 files, already imported into the game (main menu, Import Game Files)
# or copied into "~/Library/Application Support/Jazz² Resurrection/Source". They stay on this Mac: nothing here
# uploads anything, and the test level that's added comes from this repository.
#
# Usage:   Sources/Jazz2/Tests/Tools/run-probe-macos.sh [--fps 120] [--filter "g_,a_"] [--keep-build]
#   --fps N        Frame rate to measure (default 120, the ProMotion rate of MacBook Pro displays)
#   --filter P     Comma-separated scenario name prefixes, empty for the full sweep. The full sweep takes about
#                  80 minutes; the default "g_,a_" (ground and air movement) takes about 15.
# Optional: PowerShell (`brew install powershell`) to extract and compare the trace with the existing tools.
set -euo pipefail

FPS=120
FILTER="g_,a_"
while [[ $# -gt 0 ]]; do
	case "$1" in
		--fps) FPS="$2"; shift 2 ;;
		--filter) FILTER="$2"; shift 2 ;;
		*) echo "Unknown option: $1" >&2; exit 1 ;;
	esac
done

if [[ "$(uname -s)" != "Darwin" ]]; then
	echo "This script is for macOS. On Windows, follow ../README.md." >&2
	exit 1
fi

TOOLS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TESTS_DIR="$(cd "$TOOLS_DIR/.." && pwd)"
ROOT="$(cd "$TESTS_DIR/../../.." && pwd)"
DATA="$HOME/Library/Application Support/Jazz² Resurrection"
SOURCE="$DATA/Source"
CACHE="$DATA/Cache"
STAMP="$(date +%Y%m%d-%H%M%S)"
OUT="$ROOT/_probe/$STAMP-${FPS}fps"
BUILD="$ROOT/_probe/build"
mkdir -p "$OUT"

# 1. The player's own game files have to be there already, this script never fetches them
ANIMS="$(find "$SOURCE" -maxdepth 1 -iname 'anims.j2a' -print -quit 2>/dev/null || true)"
if [[ -z "$ANIMS" ]]; then
	echo "No original game files in \"$SOURCE\"." >&2
	echo "Start the game and use Import Game Files in the main menu first." >&2
	exit 1
fi

# 2. Debug build with the probe compiled in (/level is a Debug-only switch)
echo "==> Building the probe (Debug, WITH_PHYSICS_PROBE)"
cmake -S "$ROOT" -B "$BUILD" -D CMAKE_BUILD_TYPE=Debug -D WITH_PHYSICS_PROBE=ON \
	-D NCINE_PREFERRED_BACKEND=SDL2 -D CMAKE_OSX_ARCHITECTURES="$(uname -m)" >"$OUT/cmake.log"
cmake --build "$BUILD" --parallel "$(sysctl -n hw.ncpu)" >>"$OUT/cmake.log"
EXE="$BUILD/jazz2"
[[ -x "$EXE" ]] || { echo "Build finished without $EXE, see $OUT/cmake.log" >&2; exit 1; }

# 3. Test level into Source, with a comment-only script. The level's real script is the original game's probe;
#    converted, it would compile here and drive the player alongside /physics-probe (see ../README.md).
ADDED=()
cleanup() {
	# bash 3.2 (what macOS ships) treats an empty "${ADDED[@]}" as unbound under set -u
	for f in ${ADDED[@]+"${ADDED[@]}"}; do
		rm -f "$f"
	done
}
trap cleanup EXIT
for f in _pt.j2l _pt.j2as; do
	if [[ -e "$SOURCE/$f" ]]; then
		echo "\"$SOURCE/$f\" already exists, not touching it. Move it away and run again." >&2
		exit 1
	fi
done
cp "$TESTS_DIR/Level/_pt.j2l" "$SOURCE/_pt.j2l"
ADDED+=("$SOURCE/_pt.j2l")
printf '// Blanked for /physics-probe, see Sources/Jazz2/Tests/README.md\n' >"$SOURCE/_pt.j2as"
ADDED+=("$SOURCE/_pt.j2as")

# 4. The cache is rebuilt only when Source.idx is missing (or the game version or Anims.j2a changed), so the
#    added level is converted on this start. The rest of the cache is rebuilt too, which takes a minute.
if [[ -f "$CACHE/Source.idx" ]]; then
	mv "$CACHE/Source.idx" "$OUT/Source.idx.before"
fi

# 5. The run. The probe quits the game by itself when the last scenario is done.
LOG="$OUT/probe.log"
echo "==> Running scenarios \"${FILTER:-all}\" at $FPS FPS. Don't use the game window until it closes."
START=$(date +%s)
"$EXE" "/physics-probe:$FILTER" /level _pt "/log:file:$LOG" "/max-fps:$FPS" /windowed \
	>"$OUT/stdout.log" 2>&1 || true
echo "    Finished in $(( ($(date +%s) - START) / 60 )) min"

if ! grep -q '\[probe\]' "$LOG" 2>/dev/null; then
	echo "The log has no [probe] lines. See $LOG and $OUT/stdout.log." >&2
	exit 1
fi
echo "    $(grep -c '\[probe\]' "$LOG") trace rows"

# 6. Extract and compare against the committed 60 FPS set, if PowerShell is installed
if command -v pwsh >/dev/null; then
	echo "==> Comparing with the committed 60 FPS traces"
	pwsh -NoProfile -File "$TOOLS_DIR/ExtractTrace.ps1" -Path "$LOG" -Destination "$OUT/engine" -Split -Gzip
	pwsh -NoProfile -File "$TOOLS_DIR/CompareTraces.ps1" -Engine "$OUT/engine" -Original "$TESTS_DIR/Results/engine" \
		-Baseline | tee "$OUT/compare-vs-60fps.txt"
else
	echo "PowerShell isn't installed (brew install powershell), skipping the comparison."
fi

echo "==> Done. Results: $OUT"
echo "    Send probe.log (and compare-vs-60fps.txt, if there is one) for review."
