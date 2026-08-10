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

The 8x8 tile boundary does not constrain track geometry. For example, a curved
tile can use a different road-width mask on every scanline.

## Per-track metadata

Each of the eight implemented track definitions contains:

- a 40x22 ASCII tile-map stream expanded at startup
- per-circuit car starting X records plus shared Y/heading records
- ordered AI waypoint loop
- eight ordered lap-checkpoint gates with required crossing headings
- verified centreline helicopter-recovery points
- data-driven finish-line and direction-arrow positions
- eight broad-road obstacle candidates

Pointer tables select the map, racing line, waypoint speeds, and player gates
when a heat begins. This leaves one mutable 880-byte collision map in RAM while
the compact authored circuit records remain in the program image.

Coordinates are stored in track-local pixels. Each player gate also has one of
the sixteen car headings. A checkpoint is accepted only when it is the next
ordered gate and the car faces within three heading steps of that direction.
The heading may be adopted anywhere inside a corner gate; leaving the gate
without doing so reports wrong-way travel. Entering a later gate first reports
the missed checkpoint, while numerically older zones on shared pavement are
ignored without advancing lap progress.

Authoring tools should validate that starts and waypoints lie on drivable mask
pixels, that checkpoint order forms a complete lap, that gate rectangles do not
overlap, and that every checkpoint heading follows the legal route. Run
`node tools/validate-player-gates.mjs` after editing gate or recovery data.

At heat initialization an odd-stride walk through the eight obstacle candidates
selects two distinct cells for persistent oil spills. Every candidate must have
a full one-cell road border and must not overlap a finish stripe, direction
arrow, or ramp face; the elevation-route validator enforces those constraints
and tries all 32 possible start/stride layouts against all three drone routes.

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

Car collision should call this query with rotated footprint probes rather than
testing only the car center.
