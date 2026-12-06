# Track format

## Active playfield

- screen width: 320 pixels
- race playfield: 320x176 pixels
- storage grid: 40x22 tiles
- tile size: 8x8 pixels
- active map size: 880 bytes

The HUD occupies the first two text rows. Track-local pixel Y zero begins at
screen scanline 16.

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

The packed format selects only grass and full road. The mask table already
defines two curved tiles, but the current one-bit rows cannot select them.
Each `CircuitNTrackBits` row in `src/game/data.asm` is an `fcb` with five
comma-separated eight-bit binary literals. The selector reads these bytes
directly. The overview and validation tools decode them with
`tools/track-rows.mjs`.

## Per-track metadata

Each of the eight implemented track definitions contains:

- a 40x22 packed tile map expanded when the circuit loads. Each row contains five bytes, with the leftmost cell in bit 7 and road cells set to one
- per-circuit starting X positions, one Y table for Monza and one for the other seven circuits, and shared starting headings
- ordered AI waypoint loop
- eight ordered lap-checkpoint gates with required crossing headings
- verified centreline helicopter-recovery points
- data-driven finish-line and direction-arrow positions
- eight broad-road obstacle candidates

Pointer tables select the map, racing line, waypoint speeds, and player gates
when a heat begins. This leaves one mutable 880-byte collision map in RAM while
the compact authored circuit records remain in the program image.

Gate, recovery, and waypoint coordinates use track-local pixels. Grid positions
are 1/8-pixel words. Finish, arrow, and spill positions use cell coordinates.

Each player gate has one of the sixteen car headings. A checkpoint is accepted only when it is the next
ordered gate and the car faces within three heading steps of that direction.
A driver can turn to the accepted heading anywhere inside a corner gate.
Leaving before doing so counts as a wrong gate. The immediately previous
gate may be crossed again in its forward direction.
Other out-of-order gates count toward that driver's wrong-way sequence.
Monaco permits gate index 3 in reverse while index 5 is due (zero-based),
checking direction on entry and exit. Two distinct wrong gates without an
intervening accepted gate trigger a two-second warning.

For the car's top-left pixel, intermediate gates require `abs(dx) < 24` and
`abs(dy) < 20`. The eighth gate narrows the horizontal test to `abs(dx) < 8`
at the finish stripe. The last AI waypoint also aligns with the stripe.

Authoring tools should validate that starts and waypoints lie on drivable mask
pixels, that checkpoint order forms a complete lap, that gate rectangles do not
overlap, and that every checkpoint heading follows the legal route. Run
`node tools/validate-player-gates.mjs` after editing gate or recovery data.

At heat initialization a randomized start in the eight obstacle candidates
selects that entry and its successor. The candidate arrays are ordered so every
selectable pair is at least 15 cells apart by Manhattan distance. Each pair is
randomly oil/oil, water/water, or oil/water. Every candidate must have a full
one-cell road border and must not overlap a finish stripe, direction arrow, or
ramp face; the elevation-route validator enforces those constraints and tries
all 24 start/type layouts against all three drone routes.

## Elevation features

Circuit 7 uses the ordinary road map for both routes at the crossing. Its
north/south approaches start a vertical jump, while feature collision allows
east/west ground traffic through the shared crossing and blocks a non-airborne
vertical shortcut.

Circuit 8 keeps its jump gap blocked in the ordinary road map. Entering either
ramp trigger with a compatible east/west heading starts a fixed airborne
window. Track, car, steering, AI, and checkpoint collision resume at landing,
so a short or misaligned approach cannot turn the gap into a shortcut.

## Collision query

`ProbeTrackPixel` currently accepts:

- `X`: track-local pixel X, 0-319
- `B`: track-local pixel Y, 0-175

It returns carry clear for a drivable pixel and carry set for blocked or
out-of-bounds coordinates.

`CheckCurrentCarTrack` probes the top-left, top-right, bottom-left, and
bottom-right pixels of the 8x8 car. These offsets stay fixed as the sprite turns.
