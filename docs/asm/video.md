# `src/video.asm`

[Open the source](../../src/video.asm)

This module provides the lowest-level drawing primitives and the complete 8x8
font. Higher renderers assume these routines leave the bitmap plane selected.

## Banked planes

`SelectBitmapPlane` sets bit 0 of `$A7C0`; `SelectColorPlane` clears it. Both
planes appear at the same CPU addresses, so a pointer remains valid across a
bank change but refers to different physical memory. Both selectors preserve
the black border configured in `Start` by changing only bit 0. Forgetting the active
plane is one of the most destructive rendering bugs possible.

`ClearScreen` clears 4,000 words in the bitmap plane, fills 8,000 color bytes,
then restores bitmap selection. Word stores make the large clear loop smaller
and faster.

## Addressing text cells

`CellAddress` accepts column in `A` and text row in `B`, returning `X` for
`row * 8 * 40 + column`. It uses `mul` for the row product. The column is stored
into `CellAddressColumn`, an alias over the low byte of an immediate operand in
the following `addd` instruction. This is self-modifying code: compact and fast,
but non-reentrant and unsafe if interrupts could call it concurrently.

## Drawing cells and strings

`DrawCellPattern` consumes eight bytes through `U` using four `pulu d` pairs.
It writes one byte per scanline, switches plane, writes the same attribute to
the eight corresponding color bytes, and returns to bitmap mode.

`DrawString` walks a zero-terminated string and calls `DrawGlyphAtX`. The glyph
routine maps spaces, punctuation, digits, and uppercase letters to 8-byte
tables; unsupported characters use the question-mark fallback. It saves the
destination while coloring all eight rows because bank switching does not save
registers or pointers automatically.

## Data and calling contracts

`DrawCellColor` is the attribute used by cell patterns; `TextColor` is used by
glyphs. Both are mutable globals. Callers must set them deliberately when a
previous renderer may have changed them.

The font is bitmap data, one byte per row. Bit 7 is the leftmost pixel. Adding
a punctuation mark requires a comparison branch, a label, and eight bytes of
art, so even typography has measurable code/data cost.

## Lessons

- Design primitives around the hardware stride: adding 40 advances one row.
- Restore a predictable bank on every return.
- Pair bitmap and color writes; otherwise correct shapes can inherit unrelated
  foreground/background attributes.
- Self-modifying code saves bytes but must be documented as shared mutable
  state, just like any global variable.

