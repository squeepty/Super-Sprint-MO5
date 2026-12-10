# `src/game/obstacles.asm`

[Open the source](../../../src/game/obstacles.asm)

This module owns selection, static rendering, and gameplay effects for the two
persistent spills in each heat.

## Initialization

`InitRaceObstacles` clears per-car cooldowns, resolves the selected circuit's X
and Y candidate arrays, advances the shared LFSR, and masks it to choose one of
eight entries. The second spill uses the following entry with wraparound.
Every adjacent candidate pair, including the last and first, has a Manhattan
distance of at least 15 cells. The elevation validator checks the spacing and
simulates all eight starts with each of the three spill combinations.

Another random state is reduced modulo three by repeated subtraction. The
result indexes a two-byte pair in `ObstacleTypesByCombination`, producing
oil/oil, water/water, or oil/water. The maximal 255-state generator makes the
three outcomes uniform across its full cycle.

## Static-world integration

`DrawRaceObstacles` redraws each selected cell through `DrawStaticTrackCell`.
`SelectObstacleCell` is more important: the general static restoration path
calls it whenever a car/effect uncovers a cell. It returns carry set plus
`U = CellOil` and the chosen color attribute.

Oil uses the road attribute, producing a dark spill. Water masks off the road
foreground and ORs a blue foreground while reusing the exact same bitmap. This
separates shape data from color semantics.

## Collision effects

`CheckCurrentCarObstacles` ignores stopped cars, converts the car center to a
cell coordinate, and compares it with both spill cells. Center-based detection
is less twitchy than footprint-edge detection.

Each car has a cooldown measured in driving steps, including any extra Wide
drone steps. Oil advances the LFSR and turns the car one heading step left or
right, preserving its speed setting. Water halves that setting and preserves
the bearing. Movement then uses the resulting speed band.

## Extension points

Adding an obstacle type requires type constants, combination data, selection
art/color, and an effect branch. Keep static-cell selection authoritative so
cars never erase the obstacle permanently. For more than a few obstacles,
linear scans and per-cell redraws may need spatial indexing, but two entries are
cheaper than a more elaborate structure.

