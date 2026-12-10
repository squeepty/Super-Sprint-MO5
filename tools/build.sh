#!/usr/bin/env sh
set -eu

PROJECT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
SRC_DIR="$PROJECT_DIR/src"
BUILD_DIR="$PROJECT_DIR/build"
MAIN="$SRC_DIR/main.asm"
RELEASE_DIR=
ARTIFACT_SUFFIX=

TRACK_LAYOUT=${1:-wide}
case "$TRACK_LAYOUT:$#" in
    wide:0|wide:1)
        set --
        ;;
    classic:1)
        BUILD_DIR="$BUILD_DIR/classic"
        set -- --define=CLASSIC_TRACKS
        ;;
    release:1)
        TRACK_LAYOUT=wide
        RELEASE_DIR="$PROJECT_DIR/release_v1"
        ARTIFACT_SUFFIX=_v1
        set --
        ;;
    *)
        echo 'usage: tools/build.sh [wide|classic|release]' >&2
        exit 1
        ;;
esac
export TRACK_LAYOUT

if ! command -v lwasm >/dev/null 2>&1; then
    echo "error: lwasm not found. Install LWTOOLS first." >&2
    exit 1
fi

if ! command -v node >/dev/null 2>&1; then
    echo "error: node not found. Install Node.js for K7 generation." >&2
    exit 1
fi

mkdir -p "$BUILD_DIR"
OUTPUT_PREFIX="$BUILD_DIR/"
if [ -n "$RELEASE_DIR" ]; then
    if ! command -v rsvg-convert >/dev/null 2>&1; then
        echo 'error: rsvg-convert (librsvg) is required for the release overview PNG.' >&2
        exit 1
    fi
    # Build and render the whole release before replacing any published files.
    RELEASE_STAGE=$(mktemp -d "$BUILD_DIR/release-v1.XXXXXX")
    trap 'rm -rf -- "$RELEASE_STAGE"' EXIT
    trap 'exit 1' HUP INT TERM
    cd "$RELEASE_STAGE"
    OUTPUT_PREFIX=
fi

GAME_ARTIFACT="${OUTPUT_PREFIX}super-sprint-mo5$ARTIFACT_SUFFIX"
BIN_OUT="$GAME_ARTIFACT.bin"
LOADM_OUT="$GAME_ARTIFACT.loadm"
K7_OUT="$GAME_ARTIFACT.k7"
LIST_OUT="$GAME_ARTIFACT.lst"
MAP_OUT="$GAME_ARTIFACT.map"
LOAD_NOTES_OUT="${OUTPUT_PREFIX}DCMOTO_LOAD$ARTIFACT_SUFFIX.txt"
AUTOTYPE_OUT="${OUTPUT_PREFIX}DCMOTO_AUTOTYPE$ARTIFACT_SUFFIX.txt"

node "$PROJECT_DIR/tools/validate-frame-timing.mjs"
node "$PROJECT_DIR/tools/validate-race-finish.mjs"
node "$PROJECT_DIR/tools/validate-lap-records.mjs"
node "$PROJECT_DIR/tools/validate-player-gates.mjs"

lwasm \
    "$@" \
    --6809 \
    --format=raw \
    --includedir="$SRC_DIR" \
    --output="$BIN_OUT" \
    --list="$LIST_OUT" \
    --symbols \
    --map="$MAP_OUT" \
    "$MAIN"

lwasm \
    "$@" \
    --6809 \
    --format=decb \
    --includedir="$SRC_DIR" \
    --output="$LOADM_OUT" \
    "$MAIN"

node "$PROJECT_DIR/tools/make-k7.mjs" "$LOADM_OUT" "$K7_OUT" SSPRINT

BIN_SIZE=$(wc -c < "$BIN_OUT" | tr -d ' ')
LOAD_START_HEX=$(awk '
    $1 == "PROGRAM_ORIGIN" && $2 == "equ" {
        gsub(/^\$/, "", $3)
        print $3
        exit
    }
' "$SRC_DIR/constants.asm")
LOAD_END_DEC=$((0x$LOAD_START_HEX + BIN_SIZE - 1))
LOAD_END_HEX=$(printf "%04X" "$LOAD_END_DEC")

if [ "$LOAD_END_DEC" -ge $((0x9800)) ]; then
    echo 'error: binary crosses the initial stack guard at $9800.' >&2
    exit 1
fi

{
    printf "Super Sprint MO5 (%s tracks)\n\n" "$TRACK_LAYOUT"
    printf "Raw binary: %s\n" "$BIN_OUT"
    printf "Start address: $%s\n" "$LOAD_START_HEX"
    printf "End address:   $%s\n" "$LOAD_END_HEX"
    printf "Exec address:  $%s\n\n" "$LOAD_START_HEX"
    printf "Cassette: %s\n" "$K7_OUT"
    printf "Attach it in DCMOTO and run LOADM\"\",,R.\n"
} > "$LOAD_NOTES_OUT"

printf "LOADM\"\",,R\n" > "$AUTOTYPE_OUT"

if [ -n "$RELEASE_DIR" ]; then
    OVERVIEW="track-overview$ARTIFACT_SUFFIX"
    node "$PROJECT_DIR/tools/render-track-overview.mjs" "$OVERVIEW.svg" >/dev/null
    rsvg-convert "$OVERVIEW.svg" -o "$OVERVIEW.png"
    mkdir -p "$RELEASE_DIR"
    mv -f -- "$BIN_OUT" "$LOADM_OUT" "$K7_OUT" "$LIST_OUT" "$MAP_OUT" \
        "$LOAD_NOTES_OUT" "$AUTOTYPE_OUT" "$OVERVIEW.png" "$RELEASE_DIR/"
    for artifact in super-sprint-mo5.bin super-sprint-mo5.loadm super-sprint-mo5.k7 \
        super-sprint-mo5.lst super-sprint-mo5.map DCMOTO_LOAD.txt DCMOTO_AUTOTYPE.txt; do
        rm -f -- "$RELEASE_DIR/$artifact"
    done
    BIN_OUT="$RELEASE_DIR/$BIN_OUT"
    K7_OUT="$RELEASE_DIR/$K7_OUT"
fi

echo "Super Sprint MO5 assembled ($TRACK_LAYOUT tracks)"
echo "  size:       $BIN_SIZE bytes"
echo "  range:      \$$LOAD_START_HEX-\$$LOAD_END_HEX"
echo "  binary:     $BIN_OUT"
echo "  cassette:   $K7_OUT"
if [ -n "$RELEASE_DIR" ]; then
    echo "  overview:   $RELEASE_DIR/$OVERVIEW.png"
fi
