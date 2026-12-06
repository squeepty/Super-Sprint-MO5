# Super Sprint MO5

A clean-room Thomson MO5 racing game inspired by Atari's
single-screen *Super Sprint* racing format.

The game contains no original ROM data or extracted artwork. It is written from
scratch in 6809 assembly for the stock Thomson MO5.

## Build

Requirements:

- [LWTOOLS](http://www.lwtools.ca/) for `lwasm`
- Node.js for build checks and K7 generation

From the repository root:

```sh
tools/build.sh
```

The build writes `super-sprint-mo5.bin` (raw), `super-sprint-mo5.loadm`
(DECB), and `super-sprint-mo5.k7` (cassette) to `build/`, alongside the
assembler listing, symbol map, and DCMOTO load instructions.

Before assembly, the build runs four checks. To run them individually from
the repository root, use the corresponding command below.

```sh
node tools/validate-frame-timing.mjs
node tools/validate-race-finish.mjs
node tools/validate-lap-records.mjs
node tools/validate-player-gates.mjs
```

Run the additional tools from the repository root when editing circuits or handling.

| Command | What it checks or produces |
| --- | --- |
| `node tools/render-track-overview.mjs` | Checks finish stripes and starting grids, then writes `build/track-overview.svg`. |
| `node tools/validate-elevation-tracks.mjs` | Drives the AI routes on all eight circuits, including ramp crossings and all 24 spill layouts per circuit. |
| `node tools/validate-ai-collisions.mjs` | Exercises curb recovery, crash thresholds, and the Monza starting field with a stationary player on both frame parities. |
| `node tools/regress-player-trajectories.mjs` | Runs ten three-lap player simulations per circuit across five pace settings and both steering phases. Checks ordered gates, barriers, ramp launches, and false warnings. |
| `node tools/validate-track-shortcuts.mjs` | Checks for drivable gate bypasses and measures gate-to-gate route cuts. |

For DCMOTO or another MO5 emulator, attach
`build/super-sprint-mo5.k7` and run:

```text
LOADM"",,R
```

## Controls

On the title, use left/right (or Q/D) to choose a mode. Space or joystick 1 fire opens circuit selection. Either player can steer to choose a circuit and press their own accelerator to start.

| Mode | P1 (yellow) | P2 (red) |
| --- | --- | --- |
| 1 player | Joystick 1 or keyboard | AI |
| 2 joysticks | Joystick 1 | Joystick 2 |
| Joy and keys | Joystick 1 | Left/right arrows, Space for gas, Down to brake |
| 2 key sets | Q/D steer, Z for gas, S to brake | Left/right arrows steer, Up for gas, Down to brake |

On either joystick, steer left/right, hold fire for gas, and pull down to brake. Solo keyboard controls are Q/D or left/right for steering, Space for gas, and S or Down to brake.

In multiplayer the HUD shows both places. The third car across the line ends the heat and the remaining car places fourth. At the 90-second limit, unfinished cars rank by completed laps, then checkpoint progress, then grid slot. Solo also ends when P1 finishes. P1’s accelerator advances from results to circuit selection. Press T during a race to return to circuit selection, and T there to change modes.

The title starts a four-car demonstration after 20 idle seconds. A control press, the third finisher, or 20 seconds of demo racing returns to the title.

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
src/sound.asm            prioritized engine, skid, and non-blocking event audio
src/timing.asm           50 Hz gate-array pacing with 25 Hz race compensation
src/game.asm             game-module include order
src/game/state.asm       writable race and track state
src/game/data.asm        circuits, car masks, vectors, waypoints, hazards, and text
src/game/track.asm       pixel-to-track-mask collision query
src/game/obstacles.asm   randomized oil/water placement, drawing, and effects
src/game/physics.asm     fixed-point motion, barriers, laps, and ranking
src/game/ai.asm          live-vector waypoint drone drivers
src/game/rendering.asm   title, track, phased cars, HUD, and restoration
src/game/flow.asm        title, countdown, race, and results state flow
```

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md),
[docs/TRACK_FORMAT.md](docs/TRACK_FORMAT.md), and
[docs/NEXT_STEPS.md](docs/NEXT_STEPS.md). For a pedagogical, source-by-source
6809 walkthrough, start with [docs/asm/index.md](docs/asm/index.md).
