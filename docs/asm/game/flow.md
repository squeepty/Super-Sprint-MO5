# `src/game/flow.asm`

[Open the source](../../../src/game/flow.asm)

This is the orchestration layer. It advances global services, dispatches by
state, orders race subsystems, and performs screen transitions.

## Initialization and dispatch

`InitGame` initializes top-level state, explicitly clears all reserved circuit
lap records, seeds the attract timer/random state, and draws the title. DECB
loaders can skip `rmb` gaps, so the record clear cannot rely on loader-filled
memory.

Every `RunGameFrame` increments `FrameCounter`, advances the LFSR, reads input,
and runs one bounded sound burst before dispatching to title, selector, race, or
results. This guarantees edge input and audio service in every state.

## Title and selector

The title animates decorative cars. Held input resets the 20-second idle
counter. Left/right rotates among the four control modes. Space or joystick 1
fire opens circuit selection. At timeout, `StartAttractRace` derives a
circuit from random/frame state and starts a demo with all four cars on
waypoint AI at base pace.

Selector directions follow adjacency tables rather than numeric order. A
selection change recolors only affected previews/details and queues a beep.
Either human can rotate the selector or press their accelerator to start. T
returns to the mode menu. `StartNewRace` sets `HumanCount` to 0 for a demo,
1 for solo, or 2 for any multiplayer layout.

## Race update order

During an active race the order is deliberate:

```text
human lap clocks -> human controls -> AI -> physics
-> erase old footprints -> surface effects -> draw cars
-> race timer -> occasional HUD/status/rules
```

On scheduled Wide updates, physics runs the extra drone step before human
checkpoints and ranking. The extra step shares the same input poll, lap clocks,
and render pass. Logic runs while the previous frame is visible, then erase
and redraw run together to minimize single-buffer flicker. `UpdateRaceTimer`
redraws the clock glyphs every 25 race updates. The other HUD values refresh
every eight updates.

## Countdown and results

The 3-2-1 phase uses 50 Hz `RaceCountdown`. At each threshold it recolors one
lamp and queues a sound. At zero it erases the gantry, enters active phase, and
shows GO.

A normal race becomes results when physics sets `RACE_PHASE_FINISHED` after the
third car finishes, the solo player finishes, or the 90-second clock expires. P1’s accelerator advances `TrackIndex` and returns to selection with the
next circuit highlighted. An attract race retains the three-finisher rule and
instead returns to title when its race ends or 20-second budget is spent.

## Time and randomness

`UpdatePlayerLapTimer` counts only unfinished human laps and excludes attract
mode. `UpdateRaceTimer` uses a 25-to-1 subcounter. `AdvanceAttractRandom` is an
eight-bit maximal-length LFSR advanced in every state, preventing repeated
starts from producing a fixed sequence.

## Control-flow style

Many transitions end with `jmp`/`lbra` because the destination completes the
current frame; returning through an intermediate caller would waste bytes.
`RunGameFrameDone` is the common `rts`. When inserting work, consider both its
time cost and whether the current screen/plane remains valid afterward.
