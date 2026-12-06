# `src/game/ai.asm`

[Open the source](../../../src/game/ai.asm)

This module follows ordered waypoints for cars 1–3 in solo and cars 2–3 in
multiplayer. In attract mode it drives all four cars. It does not have separate movement or
collision code: AI writes the same `CarHeading` and `CarSpeed` arrays that
human controls use, then `physics.asm` moves every car through one common set
of rules.

That division is the central design idea: the AI chooses intent; physics owns
what is legal.

## Route representation

Each circuit selects parallel waypoint tables for X, Y, and target speed.
Most routes contain 16 points, allowing wraparound with `anda #15`. The dense
twin-lobes circuit contains 32 and uses `anda #31`. Powers of two turn an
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

`CarStuckTimer` increments each eligible update and is cleared whenever a
waypoint is reached. Its byte overflow after 256 updates is used as a free
timeout. At 25 race updates per second this is a little over ten seconds.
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

`SteerCurrentDrone` turns only one heading step and only on alternating update
phases. Adding `CurrentCar` to `FrameCounter` staggers the cars so they do not
all turn on the same update and form an unnaturally synchronized pack. The
subtraction `(desired - current) & 15` chooses the shorter circular direction:
differences 1..7 turn right, 8..15 turn left.

While `CarCollisionGrace` or `CarTrackEscape` is active, waypoint steering is
suspended. Physics has deliberately chosen a temporary escape bearing, and
immediately recomputing the route direction would point the drone back into
the obstacle or curb. Speed control remains active so the car can actually
leave the contact.

## Pace control

Each waypoint supplies a target speed appropriate to its following segment.
The AI eases toward it by one internal speed unit per update, producing the
same acceleration granularity as the player.

Several small adjustments create a visible field rather than four cars locked
together:

- subtracting the car index introduces a base stagger;
- car one keeps a 230/256 scale, implemented with the 6809 `mul` instruction;
- authored peak straights add per-car bonuses;
- non-corner fast sections gain one full movement band (`+8`);
- the final value is capped at `CAR_MAX_SPEED`.

The code preserves peak and corner exceptions explicitly. A broad global
speed increase would be easier, but would cause late braking, ramp failures,
and route overshoot. In this design, track data decides where speed is safe and
the generic driver adds only controlled personality.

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

To tune one circuit, prefer its waypoint and speed tables in `data.asm` before
changing the generic driver. Modify steering bands only when every circuit
shows the same systematic aiming error. Modify global pace bonuses only after
checking ramps and the densest corners.

Useful tests include full unattended three-lap runs, route wrap and finish
order, stalls after car contact, curb recovery at every heading, and attract
mode with car zero included. Run `tools/validate-elevation-tracks.mjs` to exercise drone routes on all eight
circuits and `tools/validate-ai-collisions.mjs` for the Monza starting field.
