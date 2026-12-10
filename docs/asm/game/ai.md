# `src/game/ai.asm`

[Open the source](../../../src/game/ai.asm)

This module follows ordered waypoints for Red, Cyan, and Green in solo and
for Cyan and Green in multiplayer. In attract mode it drives all four cars.
AI writes the same `CarHeading` and `CarSpeed` arrays as human controls, and
`physics.asm` applies the shared movement and collision rules.

## Route representation

Each circuit selects parallel waypoint tables for X, Y, and target speed.
Most routes contain 16 points, allowing wraparound with `anda #15`.
Interlagos contains 32 and uses `anda #31`. Powers of two turn an
otherwise expensive modulo operation into one instruction.

`CarWaypoint[n]` is the point currently pursued by car `n`. Coordinates are
authored in integer track pixels. `CheckDroneWaypoint` gets the car's integer
top-left and compares absolute X and Y differences with `AI_WAYPOINT_RADIUS`.
This is a square acceptance region rather than an exact distance circle; it is
cheap and forgiving enough for a discrete steering system.

## Update eligibility and attract mode

`UpdateDroneAI` runs only in `RACE_PHASE_ACTIVE`. The first AI car index equals `HumanCount`, which is zero in attract mode, one in solo, and two in multiplayer.
The loop skips cars that are:

- in crash recovery;
- airborne;
- fully finished; or
- performing their post-finish coast.

The race phase is checked again before each car. This is significant because a
drone earlier in the same loop may become the third finisher and end the race;
later cars must not continue accepting waypoints after that event.

## Reaching and advancing a waypoint

When a target is reached, `AdvanceDroneWaypoint` first stores a safe recovery
point, advances and wraps the route index, and derives normalized checkpoint
progress. Standard 16-point routes divide the waypoint by two. The 32-point
route divides by four, so live ranking compares circuits on the same eight-step
checkpoint scale.

Wrapping to waypoint zero increments the drone's lap. At lap three, the lap is
saturated, a short finish coast starts, and the common
`RecordCurrentCarFinish` routine records its place and possibly ends the heat.
This keeps player and drone finishing order in one implementation.

## Recovery points and stalled drones

The safe point is the authored waypoint coordinate multiplied by eight into
the physics fixed-point format. It is deliberately not the car's measured
position: a car may reach the waypoint while displaced toward a curb, whereas
the route coordinate is known to be on the racing line. Current heading and
elevation layer are saved with it.

`CarStuckTimer` increments each eligible driving step and clears when a
waypoint is reached. The byte overflows after 256 steps. That is about ten
seconds at the Classic pace of one step per race update. The extra steps in
Wide make the timeout shorter in game-clock seconds.
`RecoverCurrentDroneFromStall` teleports the drone to its last safe point,
clears speed and collision escape state, and faces it toward its current
target. This is intentionally different from a crash: the expensive visible
helicopter sequence is reserved for a confirmed high-speed road impact.

Using natural byte overflow saves a comparison and a constant, but the initial
value and every clearing path become part of the timing contract.

## Steering toward the target

`ComputeDroneDesiredHeading` calculates signed target-minus-car distances. X
is already 16-bit. Y is promoted before subtraction because a 176-pixel track
can exceed the signed range of one byte. Each absolute magnitude is saturated
to 255 for cheap later comparisons, while `AiDirectionX/Y` retain the sign.

The routine divides a quadrant into five slope bands:

```text
horizontal -> shallow -> diagonal -> steep -> vertical
```

It obtains the thresholds by shifting one magnitude right once or twice and
comparing it with the other. Combined with the two signs, those bands map to
all 16 headings. For example, a positive X and negative Y vector can select
east (0), shallow northeast (15), northeast (14), steep northeast (13), or
north (12).

This is an integer approximation to `atan2`. It needs no division, floating
point, or large angle table, yet exercises every authored sprite direction.

`SteerCurrentDrone` turns one heading step on alternating driving steps.
Adding `CurrentCar` to `FrameCounter` staggers the base steering phase.
Wide folds in the parity of `WideDroneSteerPhase`, which increments with
each extra step for that car. The subtraction `(desired - current) & 15`
chooses the shorter direction. Differences 1..7 turn right and 8..15 turn left.

While `CarCollisionGrace` or `CarTrackEscape` is active, waypoint steering is
suspended. Physics has deliberately chosen a temporary escape bearing, and
immediately recomputing the route direction would point the drone back into
the obstacle or curb. Speed control remains active so the car can actually
leave the contact.

## Pace control

Each waypoint supplies a target speed appropriate to its following segment.
The AI eases toward it by one internal speed unit per driving step.

The driver subtracts the car index from the authored target and applies a
230/256 scale to Red. Fast sections add eight speed units to the drone target,
starting at waypoint speed 46 on most circuits and 38 on Interlagos. Monza and
Zandvoort have peak waypoints at 50. At that target, Red and Cyan reach 56
(band 7) and Green reaches 55 (band 6). Cyan's peak-specific bonus already
accounts for its fast-section boost.

Wide races use `WideDronePaceCars` to schedule an extra driving step for one
drone on alternate race updates. Over 20 updates, Cyan gets five extra steps,
Green three, and Red two, for pace increases of 25%, 15%, and 10%. Each extra
step advances the waypoint driver and applies ordinary movement, collisions,
and ramp logic. Human slots are skipped. Classic races and the title demo
use one driving step per update.

## Register lessons

This file repeatedly uses `PhysicsDelta` to preserve a logical index or target
across operations that need both accumulators. Watch for these patterns:

- `lslb` converts a byte-array index into a word-array offset.
- `tfr a,b` moves an eight-bit coordinate before `clra` promotes it to `D`.
- `coma`/`comb` followed by `addd #1` forms a 16-bit absolute value.
- `mul` returns its 16-bit product in `D`; the high byte in `A` is the scaled
  8-bit result for a factor expressed over 256.

Routine calls are not register-preserving by convention. The route index is
therefore stored in memory when a later helper will reuse `B`.

## Data-quality requirements

The algorithm is deliberately small, which places responsibility on authored
routes. Waypoints must be ordered, centered on valid road, close enough that a
car cannot cut across another branch, and placed before corners early enough
for one-step steering to react. Speed targets must account for collision width
and the discrete velocity bands, not only how the centerline looks.

Recovery also assumes a waypoint is a safe landing point. A waypoint on a
pixel-thin edge can turn one route-data error into recurring collision and
recovery.

## Modifying and testing the AI

Tune an individual circuit through its waypoint and speed tables in
`data.asm`. Tune the relative pace of the Wide rivals across all circuits
through the slot distribution in `WideDronePaceCars`. Three clean laps at
125% pace take about 80% of the original time. Traffic and spills affect the
time gained in a four-car heat.

Useful tests include full unattended three-lap runs, route wrap and finish
order, stalls after car contact, curb recovery at every heading, and attract
mode with car zero included. Run `tools/validate-elevation-tracks.mjs` to
exercise drone routes on all eight circuits and `tools/validate-ai-collisions.mjs`
for the Monza starting field. Compare three-lap times in the assembled game
when changing the Wide step schedule.
