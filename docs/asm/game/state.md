# `src/game/state.asm`

[Open the source](../../../src/game/state.asm)

This file is the writable memory model. Instead of structs and dynamically
allocated objects, it declares fixed fields and parallel arrays whose addresses
are known at assembly time.

## Global state machine and clocks

`ControlMode` selects the input layout. `HumanCount` sets the boundary between
human and AI slots (0, 1, or 2). The opening bytes also hold `GameState`, `FrameCounter`, the nested `RacePhase`,
countdown/race clocks, status timers, start-light state, live position, and
finisher count. Each human has a live position, gate index, occupied zone,
wrong-way count, last wrong gate, and warning timer. `PlayerLapTime` and
`RaceBestLapTime` each hold two 16-bit values in 25 Hz ticks.
`CircuitLapRecords` reserves one word per circuit; zero is the no-record
sentinel.

`CircuitLapRecords` is declared with `rmb`. DECB/K7 output can omit reserved
regions, so a defined startup value requires an explicit initialization loop.
This is an important difference between an address reservation and initialized
data.

## Presentation and selection state

Title-car arrays keep position, drawn position, speed targets/timers, and
visibility for four decorative racers. Mini-track fields are scratch for
packing and recoloring selector previews. `TrackIndex` is the persistent
selection, while `MiniTrackIndex` often means the preview currently being
drawn or the previous selection being recolored.

## Selected-track cache

`LoadSelectedTrack` caches the circuit palette and pointers to the packed map,
waypoints, recovery points, and gate headings. Wide caches one pointer to
inclusive gate rectangles. Classic caches separate pointers to the X and Y
coordinates of each gate center.

## Structure-of-arrays car pool

Each car property is a `CAR_COUNT` array:

- `CarXFixed`/`CarYFixed` are words in 1/8-pixel units.
- speed and 16-way heading drive velocity table lookup.
- lap, checkpoint, and waypoint represent race progress.
- finished, layer, airtime, finish coast, and obstacle cooldown are independent
  state machines.

In Wide, `WideDronePaceTick` advances through the 20-update schedule and
`WideDroneSteerPhase` holds each car's count of extra steps modulo 256.
Steering uses its low bit to alternate turns across ordinary and extra steps.
`InitDroneAI` resets both when a heat begins.

This structure-of-arrays layout makes `CurrentCar` a reusable byte index. Word
arrays require `CurrentCar * 2`; byte arrays use `b,x` directly. It is compact
and cache-friendly for assembly loops, though less visually grouped than a C
struct per car.

## Restoration and effects

Drawing state records the address/position/heading used for each previous car
frame. Back-buffer arrays remain reserved from an earlier/general restoration
model, while the current renderer mostly reconstructs static cells. Three
surface-feedback slots store skid/dust coordinates, kind, lifetime, and a
round-robin cursor. Helicopters keep separate drawn positions because they can
overlap a disabled car.

Obstacle arrays store two selected cells/types plus construction/query scratch.
`ActiveTrackMap` is the 880-byte expanded tile map; `TrackTileScratch` holds one
8-row road mask assembled by the renderer.

## Recovery and shared scratch

Every car owns a safe X/Y/heading/layer, collision grace, track-escape timer,
crash phase/timer, stuck timer, and helicopter coordinates. Player labels such
as `PlayerSafeX` alias the base of the car arrays. Human gate recovery uses
offsets 0 and 2 for the two drivers’ word coordinates.

The final section contains scratch shared by collision, AI, and rendering.
These fields are not preserved across arbitrary calls. For example,
`PhysicsPixelX/Y` is a general integer coordinate, `PhysicsDelta` is a compact
temporary, and `RenderColumn/Row` are changed by nearly every static draw.

## Safe editing rules

- Keep arrays that a bulk-clear loop treats as contiguous in their expected
  order and size.
- Double indices only for word arrays; remember `ldd` overwrites `B`.
- Treat alias labels as intentional ABI, not duplicate storage.
- Initialize `rmb` state explicitly when startup correctness depends on zero.
- Document any new shared scratch and audit nested calls before reusing it.

