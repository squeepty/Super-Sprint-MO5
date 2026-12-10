# `src/game/data.asm`

[Open the source](../../../src/game/data.asm)

This file holds text, 8x8 art, palettes, starts, hazards, AI routes, player
checkpoints, movement vectors, and sprites. It includes the packed maps for
the selected build.

## Presentation data

Display strings use zero-terminated uppercase ASCII. The two HUD label
templates are fixed 13-byte fields copied into the top-row string. HUD and
result strings are writable in practice because rendering replaces digit
positions in place; although defined here, the program image resides in RAM.
Selector tables provide label pointers, screen positions, rotating-car headings,
and clockwise/counterclockwise adjacency. The selector is a graph, not a
numeric next/previous list.

`DoubleBitNibbles` expands a four-bit sprite half into eight doubled pixels for
the 16x16 selector car.

## Cell and overlay art

Most world art is eight bytes: one bitmap byte per scanline. Grass has four
sparse patterns. Curbs, finish, arrows, ramps, and oil/water use the same cell
primitive. Water reuses `CellOil`; only its color attribute changes. Four light
quadrants and four corner masks assemble the larger countdown gantry.

## Authored tracks and palettes

The build includes `tracks/wide.asm` by default and `tracks/classic.asm` when
`CLASSIC_TRACKS` is defined. Each `CircuitNTrackBits` map contains 22 rows of
five bytes. Bit 7 of the first byte is the leftmost cell. A set bit means
road. `CircuitTrackPointers` gives the race loader and selector previews
the same map. [Packed track format](../../TRACK_FORMAT.md)

`CircuitPalettes` stores four attributes per circuit in grass, road, curb,
and line order. The loader copies them as two words. The grass attribute's
high nibble supplies the dot color and the low nibble supplies the grass
background. Wide uses red dots on Suzuka, blue on Spa, and deep blue on
Interlagos.

`TrackCollisionTiles` contains one 8-byte mask per tile ID. A set bit means
drivable. The current packed map loader emits blocked or full-road IDs; the two
curve masks in this table require a map encoding that can select IDs 2 and 3.
`PixelBitMasks` maps pixel phase 0..7 to bits `$80..$01`.

## Starts, obstacles, and effects

Start X tables are words already multiplied by eight. Shared/track-specific Y
tables and heading/color arrays complete the grids. Each circuit has eight
vetted obstacle candidate cells. Consecutive candidates, including wraparound,
are separated enough that selecting a random entry and its successor yields a
reasonable pair without a costly runtime search.

`ObstacleTypesByCombination` stores the three equally selected pairs:
oil/oil, water/water, and mixed. Rear-offset and wide-mask tables orient skid
and dust effects behind all 16 headings.

## AI routes

Most circuits have 16 X/Y/speed waypoints. Interlagos has 32. Reaching the
last waypoint at the stripe wraps the target index to zero and completes an
AI lap. The shared speed arrays encode targets per segment. The driver
applies per-car scaling and fast-section bonuses, and Wide schedules extra
driving steps independently of those targets. [AI pace](ai.md#pace-control)

The X arrays are words because 320 exceeds eight bits; Y fits in bytes. Pointer
tables themselves contain words and are indexed with `TrackIndex * 2`.

## Player gates and recovery

Eight directional gate rectangles per circuit enforce ordered laps. Wide
stores both X edges as words and both Y edges as bytes. Classic stores an X
word and a Y byte for each gate center and uses fixed radii. Each heading is
one of 16 directions. Recovery positions sit on verified centerlines and
are copied when a gate is accepted. The recross tables encode Monaco's legal
shared-pavement exception. `$FF` disables it.

`PlayerCheckpointProgress` maps eight player gates into the coarser progress
scale used for ranking against AI waypoints. Finish and arrow tables drive both
initial drawing and static-cell restoration, preventing visual holes under
moving sprites.

## Movement and sprite tables

`CarVelocityX/Y` are 8 speed bands x 16 headings of signed 1/8-pixel deltas.
The runtime index is `speedBand * 16 + heading`. `CarSpriteMasks` stores one
8x8 silhouette per heading; rendering shifts rows into two adjacent bytes for
all eight horizontal phases. Flame and helicopter masks are similarly shared
across colors and cars.

## Authoring discipline

Table lengths are executable contracts. A missing waypoint byte shifts every
following label while still assembling successfully. After content edits, run
the route, gate, shortcut, elevation, collision, and trajectory validators.
Prefer pointer tables and derived counts over circuit-specific branches unless
the mechanic is genuinely unique, such as elevation crossings.

