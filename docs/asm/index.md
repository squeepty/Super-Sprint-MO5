# Assembly source guide

This directory is a source-by-source companion to Super Sprint MO5. It is
written for readers learning 6809 game development: the goal is to explain not
only what each routine does, but why the program is organized this way on a
1 MHz machine with banked video and no operating-system services in the game
loop.

## Suggested reading order

1. [main.asm](main.md) — boot, include order, and the permanent loop.
2. [constants.asm](constants.md) and [memory.asm](memory.md) — hardware,
   coordinate systems, timing units, and the memory budget.
3. [video.asm](video.md), [input.asm](input.md), [timing.asm](timing.md), and
   [sound.asm](sound.md) — the platform layer.
4. [game.asm](game.md), then [game/state.asm](game/state.md) and
   [game/data.asm](game/data.md) — how the game module is assembled and how its
   mutable and immutable halves are represented.
5. [game/track.asm](game/track.md) and
   [game/obstacles.asm](game/obstacles.md) — data selection and collision-facing
   world queries.
6. [game/flow.asm](game/flow.md) — the state machine and per-update schedule.
7. [game/physics.asm](game/physics.md), [game/ai.asm](game/ai.md), and
   [game/rendering.asm](game/rendering.md) — the largest behavioral modules.

## The assembled program

LWASM sees one translation unit. `main.asm` includes the platform files and
then `game.asm`, which includes the game modules. `game/data.asm` selects
the Wide or Classic source tables at assembly time. Labels are global, calls
use direct `jsr`/`jmp` instructions, and source order determines the final
memory layout. [Build variants](../../README.md#build)

The central update relationship is:

```text
WaitFrame -> RunGameFrame
                 |
                 +-- input and bounded audio
                 +-- state-specific logic
                 +-- controls / AI / physics
                 +-- erase old moving footprints
                 +-- redraw effects and cars
                 +-- clocks, HUD, rules, transition
```

The renderer and physics communicate through fixed global scratch fields. This
is common in small assembly programs: it saves stack space and instruction
bytes, but it makes routines non-reentrant and gives call order real semantic
importance.

## 6809 conventions used here

- `A` and `B` are eight-bit accumulators; together they form the 16-bit `D`
  register. Loading `D` overwrites both `A` and `B`.
- `X`, `Y`, and `U` are 16-bit index registers. `X` usually addresses arrays,
  `U` often addresses a second array or sprite, and `Y` is frequently a
  16-bit loop counter.
- `b,x` is an indexed read using signed accumulator `B` as the offset. When an
  array stores words, the code commonly doubles the logical index with `lslb`.
- Carry is the normal Boolean return channel. Query routines document whether
  carry set means collision/found/ended; callers use `bcs`, `bcc`, `blo`, and
  `bhs` accordingly.
- `fcb`, `fdb`, and `rmb` declare bytes, words, and reserved storage. Reserved
  storage is not guaranteed to be initialized by every output format; startup
  code must explicitly clear any `rmb` region that requires a defined value.
- Long branches (`lbeq`, `lbne`, `lbra`) cross large modules. Short branches
  save bytes but have a limited displacement.
- Several hot paths deliberately reuse global scratch. Do not assume register
  or scratch preservation unless a routine says so.

## Coordinate and time systems

The display is 320x200 pixels, represented as 40 bytes per scanline. A video
byte covers eight horizontal pixels and has one associated color attribute.
The race uses the top two text rows for HUD, 40x22 cells for its 320x176 track,
and the final text row for status.

Cars store X and Y as unsigned 1/8-pixel fixed-point words. Integer track
pixels are obtained by shifting right three times. Each authored circuit packs 40x22 road/grass bits into 110 bytes. The race
loader expands those bits into tile IDs, and collision tests individual bits
in the corresponding 8x8 masks.

Presentation screens follow the 50 Hz video cadence. Race clocks and lap
records use 25 race updates per second. Airtime, collision cooldowns, and
drone steering use individual driving steps. Wide can give one drone an extra
step inside a race update.

## How to study or modify a routine

Before editing a label, identify its inputs, outputs, scratch fields, and
callers with `rg`. Check whether `B` is still an index after an `ldd`, whether a
call may change the selected video plane, and whether the routine returns with
carry as a result. After changes, run `tools/build.sh`; the repository also has
validators for timing, finish order, lap records, routes, gates, ramps, and
collision behavior.

