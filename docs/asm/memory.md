# `src/memory.asm`

[Open the source](../../src/memory.asm)

This file documents the memory contract without emitting code. The MO5 maps a
bank-selected 8,000-byte video plane at `$0000-$1F3F`. The program begins at
`$4000`; the stack starts at `$9FFF` and grows downward.

The build rejects a binary reaching `$9800`. That guard is deliberately below
the initial stack pointer, reserving room for nested `jsr`, saved registers,
interrupt-era safety, and temporary stack values. A successful assembly is not
enough: code can assemble while leaving too little runtime stack.

Each authored circuit takes 110 bytes. The active track is an 880-byte mutable
expansion of one circuit.
Keeping only one expanded map trades a small load-time conversion for major
memory savings. Car masks are similarly shared by color rather than duplicated.

Pedagogically, this is a useful distinction:

- `fcb`/`fdb` emit initialized bytes into every load format.
- `rmb` reserves addresses but DECB/K7 blocks may skip those bytes. RAM contents
  can therefore be undefined unless startup code clears the region.
- The stack consumes memory dynamically from the high end; code/data consume it
  statically from the low end. The guard keeps them apart.

Use the size/range printed by `tools/build.sh` after every substantial feature.

