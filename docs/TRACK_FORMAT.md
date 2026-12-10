# Track format

## Circuit layouts

Both builds contain Monza, Monaco, Suzuka, Spa, Imola, Interlagos, Singapore,
and Zandvoort in that order. Wide adds 24–37% more road area per circuit.
Monaco's eastern grass divider reaches the outer verge to separate the two
legs. Singapore and Zandvoort retain their ramp crossings.
Classic contains the original circuit maps. [Wide overview](../release_v1/track-overview_v1.png)

The build selects one set of maps at assembly time. Circuit tools use Wide by
default and accept `TRACK_LAYOUT=classic` to inspect the original layouts.
[Wide map source](../src/game/tracks/wide.asm) · [Classic map source](../src/game/tracks/classic.asm)

## Active playfield

The race playfield is 320×176 pixels, stored as a 40×22 grid of 8×8 tiles.
The expanded map takes 880 bytes. The HUD occupies the first two text rows,
so track-local pixel Y zero begins at screen scanline 16.

## Tile records

The active track stores one byte per 8x8 cell. Zero is grass and one is road.
The collision table maps those identifiers to eight pixel-mask rows:

```text
TrackCollisionTiles:
    8 collision bytes per tile
```

In collision data, a set bit is drivable and a clear bit is blocked. Visual
curbs are derived from blocked neighbours when the track is drawn, so the
barrier art and collision map cannot disagree.

Each `CircuitNTrackBits` row is an `fcb` with five comma-separated eight-bit
binary literals. The leftmost cell is bit 7 of the first byte. The selector
and race loader read the same packed map. The two curved tile masks in the
collision table are reserved for a future encoding.

## Per-track metadata

Each of the eight implemented track definitions contains:

- a 110-byte packed map expanded when a heat begins
- per-circuit starting X positions, one Y table for Monza and one for the other seven circuits, and shared starting headings
- ordered AI waypoint loop
- eight ordered lap-checkpoint gates with required crossing headings
- verified centreline helicopter-recovery points
- data-driven finish-line and direction-arrow positions
- eight broad-road obstacle candidates

The loader caches pointers to the selected map, racing line, waypoint speeds,
and gate metadata. The active collision map holds the expanded tiles for the
current circuit.

Gate, recovery, and waypoint coordinates use track-local pixels. Grid positions
are 1/8-pixel words. Finish, arrow, and spill positions use cell coordinates.

Each player gate has one of the sixteen car headings. The next gate in the
sequence is accepted when the complete car footprint is on road and the
heading is within three steps of the gate direction. A driver can turn to the
accepted heading anywhere inside a corner gate.
Leaving before doing so counts as a wrong gate. The immediately previous
gate may be crossed again in its forward direction.
Other out-of-order gates count toward that driver's wrong-way sequence.
Monaco permits gate index 3 in reverse while index 5 is due (zero-based),
checking direction on entry and exit. Two distinct wrong gates without an
intervening accepted gate trigger a two-second warning.

Gate rectangles use the car's top-left pixel. Classic intermediate gates
require `abs(dx) < 24` and `abs(dy) < 20`. Wide uses inclusive left, right, top,
and bottom coordinates in `CircuitNWidePlayerGateBounds` to follow the widened
road. Both layouts use `abs(dx) < 8` at the finish stripe, and the Wide finish
gate covers the full height of the stripe. The last AI waypoint also aligns
with the stripe.

Authoring tools should validate that starts and waypoints lie on drivable mask
pixels, that checkpoint order forms a complete lap, that gate rectangles do not
overlap, and that every checkpoint heading follows the legal route. Run
`node tools/validate-player-gates.mjs` after editing gate or recovery data.

At heat initialization a randomized start in the eight obstacle candidates
selects that entry and its successor. The candidate arrays are ordered so every
selectable pair is at least 15 cells apart by Manhattan distance. Each pair is
randomly oil/oil, water/water, or oil/water. Each candidate needs a full
one-cell road border and a cell clear of the finish stripe, arrows, and ramp
faces. The elevation-route validator enforces those constraints and tries all
24 start/type layouts against all three drone routes.

## Elevation features

Singapore (circuit 7) uses the ordinary road map for both routes at the
crossing. Its north/south approaches start a vertical jump. Feature collision
allows east/west ground traffic through the crossing and blocks a ground-level
north/south shortcut.

Zandvoort (circuit 8) keeps its jump gap blocked in the ordinary road map.
Entering either ramp trigger with a compatible east/west heading starts a
27-step airborne window. Landing checks the full footprint against the road.
An extra Wide drone step advances both movement and the airtime timer, so
the launch covers the same distance for a given speed band.

## Collision query

`ProbeTrackPixel` currently accepts:

- `X`: track-local pixel X, 0-319
- `B`: track-local pixel Y, 0-175

It returns carry clear for a drivable pixel and carry set for blocked or
out-of-bounds coordinates.

`CheckCurrentCarTrack` probes the top-left, top-right, bottom-left, and
bottom-right pixels of the 8x8 car. These offsets stay fixed as the sprite turns.
