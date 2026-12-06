#!/usr/bin/env sh
set -eu

PROJECT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
SRC_DIR="$PROJECT_DIR/src"
BUILD_DIR="$PROJECT_DIR/build"
MAIN="$SRC_DIR/main.asm"

BIN_OUT="$BUILD_DIR/super-sprint-mo5.bin"
LOADM_OUT="$BUILD_DIR/super-sprint-mo5.loadm"
K7_OUT="$BUILD_DIR/super-sprint-mo5.k7"
LIST_OUT="$BUILD_DIR/super-sprint-mo5.lst"
MAP_OUT="$BUILD_DIR/super-sprint-mo5.map"
LOAD_NOTES_OUT="$BUILD_DIR/DCMOTO_LOAD.txt"
AUTOTYPE_OUT="$BUILD_DIR/DCMOTO_AUTOTYPE.txt"

if ! command -v lwasm >/dev/null 2>&1; then
    echo "error: lwasm not found. Install LWTOOLS first." >&2
    exit 1
fi

if ! command -v node >/dev/null 2>&1; then
    echo "error: node not found. Install Node.js for K7 generation." >&2
    exit 1
fi

mkdir -p "$BUILD_DIR"

node "$PROJECT_DIR/tools/validate-frame-timing.mjs"
node "$PROJECT_DIR/tools/validate-race-finish.mjs"
node "$PROJECT_DIR/tools/validate-lap-records.mjs"
node "$PROJECT_DIR/tools/validate-player-gates.mjs"

lwasm \
    --6809 \
    --format=raw \
    --includedir="$SRC_DIR" \
    --output="$BIN_OUT" \
    --list="$LIST_OUT" \
    --symbols \
    --map="$MAP_OUT" \
    "$MAIN"

lwasm \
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
    printf "Super Sprint MO5\n\n"
    printf "Raw binary: %s\n" "$BIN_OUT"
    printf "Start address: $%s\n" "$LOAD_START_HEX"
    printf "End address:   $%s\n" "$LOAD_END_HEX"
    printf "Exec address:  $%s\n\n" "$LOAD_START_HEX"
    printf "Cassette: %s\n" "$K7_OUT"
    printf "Attach it in DCMOTO and run LOADM\"\",,R.\n"
} > "$LOAD_NOTES_OUT"

printf "LOADM\"\",,R\n" > "$AUTOTYPE_OUT"

echo "Super Sprint MO5 assembled"
echo "  size:       $BIN_SIZE bytes"
echo "  range:      \$$LOAD_START_HEX-\$$LOAD_END_HEX"
echo "  binary:     $BIN_OUT"
echo "  cassette:   $K7_OUT"
