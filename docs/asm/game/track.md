# `src/game/track.asm`

[Open the source](../../../src/game/track.asm)

This module turns the selected circuit's static tables into a hot runtime cache
and exposes the pixel-level road query used by physics.

## `LoadSelectedTrack`

`TrackIndex * 4` addresses the interleaved palette table. Two `ldd/std`
copies load the four adjacent attributes. The loader caches `TrackIndex * 2`
in `TrackDataOffset` to select word pointers for the packed map, AI waypoints
and speeds, recovery points, and gate headings. Classic uses the same offset
to select gate centers. Wide uses a 48-byte stride into the packed gate
rectangles, with eight six-byte records per circuit.

The loader expands 110 packed bytes into 880 cells in `ActiveTrackMap`,
consuming the most significant bit first. A set bit becomes a road cell.

## `ProbeTrackPixel`

Inputs are X pixel in register `X` and Y pixel in `B`. Carry clear means road;
carry set means blocked or outside. The routine first saves inputs because its
arithmetic reuses the registers.

Address calculation proceeds in layers:

1. Reject X >= 320 or Y >= 176 with unsigned comparisons.
2. Compute `(Y >> 3) * 40` using `mul`.
3. Add `X >> 3` for the tile offset.
4. Multiply tile ID by eight and add `Y & 7` for the collision-mask row.
5. AND that row with `PixelBitMasks[X & 7]`.

This design allows an 8x8 tile to have any collision silhouette even though
the current loader selects only full-road/full-blocked masks. Physics calls
the query for all four car-footprint corners.

## 6809 lessons

- Three `lsra/rorb` pairs shift a 16-bit unsigned `D` value right by three.
- `lda d,u` uses a 16-bit offset and is useful for the 880-byte map.
- Carry is explicitly set/cleared with `orcc #1` and `andcc #$FE`.
- Bounds must be checked before narrowing a word coordinate to its low byte.

To add genuinely pixel-shaped curve tiles, author numeric/encoded tile IDs,
preserve those IDs during loading, use the existing curve masks or add new
eight-row masks, and draw matching curb art.

