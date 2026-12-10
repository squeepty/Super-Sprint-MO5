# `src/constants.asm`

[Open the source](../../src/constants.asm)

This file is the shared vocabulary of the program. Its `equ` declarations emit
no bytes; they replace unexplained literals with contracts that every module
can share.

## Hardware and memory constants

`PROGRAM_ORIGIN`, `STACK_TOP`, and `STACK_GUARD` define the load/stack layout.
The `$A7xx` symbols name MO5 video, keyboard, joystick PIA, sound, and gate-array
registers. `SOUND_BUZZER_PORT` intentionally aliases `KEYBOARD_PORT`: both
functions share the same hardware location, so input and audio code must leave
it in a usable state.

## Display and color model

The bitmap is 40 bytes x 200 scanlines. `VIDEO_BITMAP_BASE` and
`VIDEO_COLOR_BASE` have the same CPU address because `$A7C0` selects which
physical plane is visible to the processor.

MO5 attributes contain foreground in the high nibble and background in the low
nibble. Track asphalt normally occupies the background nibble, preserving the
foreground for curbs, text, cars, water, skid marks, and dust. A color constant
is therefore often a complete attribute byte, not a simple palette index.

## Input and state constants

DPAD and action masks are normalized bits independent of keyboard/joystick
hardware. `MODE_SOLO`, `MODE_JOYSTICKS`, `MODE_MIXED`, and `MODE_KEYBOARD`
select the four control layouts. Selector values are keyboard-matrix scan codes. `GAME_STATE_*` is the
outer state machine; `RACE_PHASE_*` is a nested state used only while racing.

There are two time domains:

- `VIDEO_FRAMES_PER_SECOND = 50` for title, selector, and countdown pacing.
- `RACE_UPDATES_PER_SECOND = 25` for active-race clocks and records.

Ramps and per-car collision timers also use driving steps. A Wide opponent can
take two steps in one race update, so an airtime value such as `RAMP_AIR_FRAMES`
counts down once per movement step.

## Geometry and fixed point

Track cells are 8x8 pixels. The 40x22 active map exactly covers the 320x176
playfield below the HUD. Cars use three fractional bits, so a fixed coordinate
of `pixel * 8 + fraction` supports smooth motion without division. Maximum
coordinates include the 8x8 footprint and allow all fractional phases.

Sixteen headings form a circular space: 0 east, 4 south, 8 west, 12 north,
with intermediate directions between them. Masking with `$0F` wraps turns.
Speed 0..63 maps to eight movement bands by shifting right three bits.

## Rules and effects

The file centralizes lap count, third-finisher ending, collision grace, crash
threshold, helicopter phases, obstacle types/cooldowns, surface-feedback slots,
waypoint counts, Classic checkpoint radii, and ramp trigger rectangles. Wide
checkpoint rectangles live alongside the maps in `game/tracks/wide.asm`.
Changes to geometry or timings should be checked against the authored tables
and validators. [Track format](../TRACK_FORMAT.md)

## Sound budget

Numeric sound types encode priority: larger event values replace smaller ones.
Cycle and delay limits bound the busy work performed in one update. They are a
timing promise, not merely tone design parameters.

## Safe modification checklist

- Search every use before changing array counts or masks.
- Keep power-of-two counts where code wraps with `anda #count-1`.
- Recalculate tables when changing headings, speed bands, or tile counts.
- State a time unit in the symbol name or defining expression.
- Remember that multiplication in assembly may be compile-time (`equ`) or
  runtime (`mul`); these constants are resolved by LWASM.

