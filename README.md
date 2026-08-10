# Super Sprint MO5

A clean-room Thomson MO5 racing game inspired by Atari's
single-screen *Super Sprint* racing format.

The game contains no original ROM data or extracted artwork. It is written from
scratch in 6809 assembly for the stock Thomson MO5.

## Current status

Eight complete four-lap heats are playable:

- eight selectable 320x176 single-screen circuits with curbs and finish lines
- circuit 1 is the original MO5 oval; circuits 2 through 6 use distinct
  grass-enforced ribbons derived from the supplied track silhouettes
- circuit 7 has a north-south ramp jump over its horizontal crossing; circuit 8
  has an east-west ramp jump across a blocked gap
- one player car and three independently paced waypoint drones
- pixel-positioned cars with 16 directional silhouettes
- 1/8-pixel motion, acceleration, coasting, braking, and shared collision rules:
  car contact keeps position and bearing while reducing speed, with helicopter
  recovery only for track crashes at the maximum displayed speed of 7; the
  aircraft enters, carries the car to its recovery point, drops it, and leaves
  the circuit
- per-circuit racing lines, directional checkpoints with wrong-way warnings,
  four laps, a 90-second race clock, and live position
- title circuit selection, grid, 3-2-1-GO countdown, results, and one-bit cues
- randomized hazards on every heat: two persistent oil spills alter bearing
- 20-second title attract mode with random circuits and four AI-driven cars
- raw binary, DECB `LOADM`, and K7 cassette outputs

Arcade layout reference: [Super Sprint at Museum of the
Game](https://www.arcade-museum.com/Videogame/super-sprint).

## Build

Requirements:

- [LWTOOLS](http://www.lwtools.ca/) for `lwasm`
- Node.js for K7 generation

From the repository root:

```sh
tools/build.sh
```

Outputs are written to `build/`.

Regenerate the exact eight-circuit overview from the assembly track data with:

```sh
node tools/render-track-overview.mjs
```

Exercise every AI route through repeated simulated laps, including both
vertical and horizontal ramp transitions, with:

```sh
node tools/validate-elevation-tracks.mjs
```

Exercise the Track 1 starting field with a stationary player, shared car
collisions, and both frame parities with:

```sh
node tools/validate-ai-collisions.mjs
```

Audit every circuit's ordered checkpoint coverage, drivable gate bypasses,
and gate-to-gate route cuts with:

```sh
node tools/validate-player-gates.mjs
node tools/validate-track-shortcuts.mjs
```

For DCMOTO or another MO5 emulator, attach
`build/super-sprint-mo5.k7` and run:

```text
LOADM"",,R
```

## Controls

| Input | Action |
| --- | --- |
| Left / `Q` | Steer left |
| Right / `D` | Steer right |
| Fire / Space | Accelerate; starts from the title |
| Down / `S` | Brake in a race; next circuit on the title |
| Up | Previous circuit on the title |
| `T` | Return to the title during a race |

The MO5 one-button joystick is supported as well as the keyboard.
Leaving the title untouched for 20 seconds starts an automatic demonstration;
any control returns it to the title.

## Rendering model

Cars are not locked to the MO5's eight-pixel video-byte grid. X positions use
eight shifted phases and Y positions address individual scanlines, giving true
one-pixel placement. Sixteen masks cover the cardinal, diagonal, and
intermediate headings; all four cars share the masks and use separate colors.

## Source layout

```text
src/main.asm             entry point and include order
src/constants.asm        MO5 hardware and game contracts
src/memory.asm           memory map and stack guard
src/video.asm            banked video and compact font primitives
src/input.asm            keyboard and one-button joystick normalization
src/sound.asm            countdown, start, crash, and finish cues
src/timing.asm           calibrated 1 MHz frame delay
src/game/state.asm       writable race and track state
src/game/data.asm        circuits, car masks, vectors, waypoints, hazards, and text
src/game/track.asm       pixel-to-track-mask collision query
src/game/obstacles.asm   randomized oil-spill placement, drawing, and effects
src/game/physics.asm     fixed-point motion, barriers, laps, and ranking
src/game/ai.asm          live-vector waypoint drone drivers
src/game/rendering.asm   title, track, phased cars, HUD, and restoration
src/game/flow.asm        title, countdown, race, and results state flow
```

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md),
[docs/TRACK_FORMAT.md](docs/TRACK_FORMAT.md), and
[docs/NEXT_STEPS.md](docs/NEXT_STEPS.md).
