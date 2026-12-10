# `src/game/physics.asm`

[Open the source](../../../src/game/physics.asm)

This module turns controls and AI decisions into movement. It owns fixed-point
integration, road and car collision, ramps, crash recovery, player checkpoint
rules, lap records, finish order, and live race position. It is the most
stateful part of the game, so it is also the best file in which to learn how a
small assembly program replaces objects and function parameters with parallel
arrays and shared scratch fields.

## The car model

There are four cars. Per-car properties are stored in parallel arrays such as
`CarXFixed`, `CarYFixed`, `CarSpeed`, `CarHeading`, and `CarLap`. `CurrentCar`
is the logical object pointer: load it into `B`, choose an array in `X`, and
`b,x` addresses that car's byte. Word arrays require the index to be doubled
first.

Positions use unsigned 1/8-pixel fixed point. For example, an X value of 803
means pixel 100 plus 3/8. The low three bits retain subpixel movement, while
`GetCurrentCarPixel` shifts each word right three times to obtain the integer
top-left used by rendering and collision.

Heading is a value from 0 through 15, wrapping with `anda #$0F`. The compass
used throughout the game is:

```text
            12 north
       10 NW          NE 14
    8 west              east 0
        6 SW          SE 2
             4 south
```

Odd headings are the shallow or steep intermediate directions. Speed is an
internal value from 0 through 63. Bits 3–5 choose one of eight movement bands. The lower three bits
allow speed to change between band boundaries.

## Race initialization

`InitRacePhysics` resets global race counters, the three-step countdown, the
90-second clock, surface effects, finish order, player gate state, and the
per-car recovery flags. It then selects circuit-specific start-coordinate
tables and copies their words into the live position arrays.

The bulk clear beginning at `CarSpeed` depends on the consecutive state layout
declared in `state.asm`. This is compact, but it is an implicit contract:
inserting a field in the middle of that block or changing an array length
requires rechecking the byte count. The routine also seeds safe recovery
positions from the starting grid. Player gates and drone waypoints replace
those seeds as the race progresses.

## Player controls

`UpdatePlayerControls` calls `DriveHumanCar` for each human slot. Y selects
the car and X points to that driver’s held input pair. Finished, coasting,
airborne, and recovering cars skip input.

- Down subtracts three speed units, saturating at zero.
- The driver's accelerator adds one unit, saturating at `CAR_MAX_SPEED`.
- Releasing both coasts by one unit every fourth update.
- Left or right changes one of the 16 headings every other update, provided
  speed is at least four.

These rates use the shared race update. The race clock uses 25 updates per
second, so a frame-mask change affects steering or coasting time.

## Per-update movement pipeline

`UpdateRacePhysics` iterates over the four car slots. It moves each unfinished
car and advances any finish coast. Wide then gives one eligible drone an
extra driving step on alternate race updates through `UpdateWideDronePace`.
Each step runs the ordinary movement and collision pipeline separately.
After movement, the code applies human gate rules and updates human positions.

For one car, `MoveCurrentCar` follows this order:

```text
save old X/Y
    |
    +-- crash state? -> advance recovery and return
    |
decrement collision, curb-escape, and obstacle cooldowns
    |
detect/launch ramp feature
    |
lookup velocity from speed band + heading; add to X/Y
    |
    +-- finish coast? -> keep presentation movement and return
    |
test car overlap -> reduce speed and add separation grace
    |
test four road corners and elevation rules
    |                   |
    | clear             +-- blocked at low speed: rollback, stop, face inward
    |                   +-- blocked at high speed: rollback, crash recovery
    |
test oil/water obstacles
```

Saving `OldCarX` and `OldCarY` before integration makes collision resolution
transactional: a movement step is either accepted or both axes are restored.
The source explicitly reloads the doubled car index after `ldd`, because `D`
is the `A:B` pair and therefore loading a coordinate destroys the previous
value of `B`. This is a particularly important 6809 lesson.

## Table-driven velocity

The movement-table index is `(speed >> 3) * 16 + heading`. `CarVelocityX` and
`CarVelocityY` contain signed byte deltas in 1/8-pixel units. A table lookup is
cheaper and more predictable than trigonometry, and it guarantees matching X
and Y behavior for every car.

The signed byte is promoted with `sex` before being added to the position word.
This preserves negative west/north deltas. Treating it as unsigned would make
a small negative step look like a jump of roughly 32 pixels.

## Road collision and the carry flag

`CheckCurrentCarTrack` tests the four corners of the 8x8 footprint with
`ProbeTrackPixel`. Each blocked corner contributes a bit:

```text
bit 0: top-left       bit 1: top-right
bit 2: bottom-left    bit 3: bottom-right
```

It returns carry set when the footprint is invalid. Testing all four corners,
rather than only the sprite origin, prevents most curb tunnelling and makes the
pixel masks in `TrackCollisionTiles` meaningful to the entire car.

`SelectCurrentCarTrackImpactHeading` converts the corner mask into an inward
heading. The two opposite-corner masks need special handling because they
describe a diagonal strip with two possible escape directions; the current
bearing selects the forward one. An all-corner collision reverses the car.
Elevation-only blocking has no corner normal and falls back to a deterministic
left/right impact turn.

A low-speed impact restores the previous position, clears speed, installs an
escape heading, and keeps that heading latched briefly through
`CarTrackEscape`. A hit at or above `CAR_CRASH_SPEED` instead begins the
flame/helicopter sequence. Collision grace deliberately caps secondary curb
contact below the crash threshold, so one car cannot push another into an
immediate helicopter accident.

## Car-to-car collision

`CheckCurrentCarCars` performs axis-aligned 8x8 overlap in fixed-point units.
It ignores the current car, airborne cars, crashed cars, finish-coasting cars,
cars on another elevation layer, and either participant while collision grace
is active.

Unlike a curb hit, car contact keeps the newly completed position and bearing.
`MoveCurrentCarCarImpact` halves velocity, caps it below wall-crash speed, and
gives both cars a shared non-blocking interval. That interval is not visual
invulnerability: road collision still applies. Its purpose is to let the pair
separate instead of detecting the same overlap forever.

## Ramps and elevation

`UpdateCurrentCarFeatures` dispatches only for the circuits with authored
ramps. Trigger rectangles accept a compatible approach heading, snap the
bearing to the intended cardinal direction, enforce a minimum launch speed,
and set `CarAirTimer` to 27 driving steps. Launch clears `CarLayer` to zero.
The airtime counter advances with each movement step, including extra
Wide drone steps, keeping the horizontal jump distance tied to the launch band.

While airborne, normal steering, traffic collision, and road probing are
suspended. The fixed velocity continues to move the car across cells that are
genuinely blocked at ground level. On the last airborne step, ordinary track
collision is re-enabled so an undershoot or overshoot cannot land on grass.
`MarkRampGapFootprint` and `CheckCurrentCarFeatureTrack` distinguish the two
kinds of crossing: an east/west ground route may remain valid while a
north/south traversal requires a launch.

Rendering uses the same timer to compute the apparent height of the jump.

## Crash and helicopter recovery

A high-speed curb crash is a finite-state machine held in per-car arrays:

```text
flame -> helicopter enter -> carry to safe point -> helicopter exit -> drive
```

`StartCurrentCarCrashRecovery` first validates that the rolled-back coordinate
is on-screen, clears motion/conflicting states, starts the flame timer, and
queues crash audio. Entry chooses the farther horizontal screen edge. Carry
moves X and Y toward the latest safe centerline point by bounded fixed steps.
Exit chooses the nearer edge and restores heading and elevation layer.

Every motion phase has a timeout and a final snap. Those guards matter in a
game with global mutable coordinates: one corrupt or extreme value must not
strand a car forever. After the helicopter leaves, collision grace prevents an
immediate pile-up at the drop point. For the player, the previous gate remains
latched so recovery itself cannot be interpreted as a missed checkpoint.

The small X/Y helper routines illustrate saturating movement toward a target:
add or subtract one step, compare again, and load the exact target rather than
allowing an overshoot to oscillate around it.

## Ordered player gates

`FindPlayerGateZone` searches the authored gate rectangles using the car's
top-left pixel. Wide reads inclusive bounds. Classic uses the gate center
and radius. The next gate is accepted when the car faces within three
heading steps of the required direction, including when the driver turns
while inside the gate. The occupancy latch prevents duplicate crossings.
A lap completes after the eighth accepted gate.

The finish gate uses an eight-pixel horizontal radius around the stripe's
X coordinate with strict bounds. A legal car moving east can register the
crossing when its leading edge first overlaps the stripe. Wide extends the
vertical bounds to cover the full visible stripe.

The logic also handles several less obvious cases:

- Re-entering the immediately previous gate backward is a wrong-way event.
- Touching an unrelated gate is treated as a skipped checkpoint.
- Leaving the accepted gate after turning around inside it is rejected.
- Monaco has one explicit shared-pavement recross exception, and it must be
  crossed in the reverse of that gate's normal direction.
- A gate is ignored until the complete car footprint is on valid road.

Two consecutive distinct wrong-way checkpoints trigger a timed warning for that
driver. P1 and P2 each track their expected gate, occupied zone, last wrong gate,
and warning timer. The status row names both drivers if their warnings overlap.
Passing a valid gate clears that driver’s sequence and updates their recovery point.
This separation of authored rules from generic code makes tracks verifiable by
the repository's gate and shortcut validators.

## Lap time, records, and finish order

At each full gate wrap, `RecordPlayerLapTime` updates the provisional best and
resets the current driver's clock. `CommitPlayerLapRecord` runs only on that
driver's third-lap finish. A timeout or abandoned race discards any unfinished
driver's candidate.

Both routines use U as the driver's word offset (0 for P1, 2 for P2).
`cmpd PlayerLapTime,u` compares the provisional best with that driver's
completed lap. At the finish, `cmpd RaceBestLapTime,u` compares the shared
circuit record with the finishing driver's fastest lap.

`RecordCurrentCarFinish` counts crossings and records each human finisher’s place. Multiplayer ends on the third crossing. Solo also ends when P1 finishes.

`UpdateRacePosition` ranks unfinished drivers by completed laps, checkpoint progress, and grid slot.

## Scratch and calling contracts

The important shared temporaries are `OldCarX/Y`, `PhysicsPixelX/Y`,
`PhysicsDelta`, the collision-coordinate words, and the blocked-corner fields.
None are re-entrant. A helper may overwrite them, and many routines also leave
`CurrentCar` as part of their result context.

Carry is an API here, not incidental arithmetic state:

- `CheckCurrentCarTrack`: set means blocked.
- `CheckCurrentCarCars`: set means another car overlaps.
- `CheckPlayerGateZone`: set means inside.
- gate direction helpers: set means direction accepted.

When adding a call between a query and its branch, verify that the inserted
routine does not alter condition codes.

## Safe extension strategy

For a new surface or feature, decide first whether it changes bearing,
velocity, layer, or collision eligibility. Insert it in the movement pipeline
only after identifying which position—old or newly integrated—it should test.
Use a per-car cooldown for an effect that would otherwise retrigger every
overlapping update.

After physics changes, test at least: all 16 headings at road edges, two-car
separation near a curb, ramp entry and bad landing, third-finisher termination,
timeout, reverse gates, and recovery near every screen edge. The repository's
trajectory, collision, elevation, gate, finish, and record validators encode
many of these invariants.
