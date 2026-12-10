# `src/memory.asm`

[Open the source](../../src/memory.asm)

This file documents the memory contract without emitting code. The MO5 maps a
bank-selected 8,000-byte video plane at `$0000-$1F3F`. The program begins at
`$4000`; the stack starts at `$9FFF` and grows downward.

The build rejects a binary reaching `$9800`. That guard is deliberately below
the initial stack pointer, reserving room for nested `jsr`, saved registers,
interrupt-era safety, and temporary stack values. A successful assembly is not
enough: code can assemble while leaving too little runtime stack.

Each packed map takes 110 bytes. A build stores one set of eight packed maps
and reserves 880 writable bytes for the active circuit. The Wide checkpoint
bounds add six bytes per gate. All cars share the same heading masks.

Pedagogically, this is a useful distinction:

- `fcb`/`fdb` emit initialized bytes into every load format.
- `rmb` reserves addresses but DECB/K7 blocks may skip those bytes. RAM contents
  can therefore be undefined unless startup code clears the region.
- The stack consumes memory dynamically from the high end; code/data consume it
  statically from the low end. The guard keeps them apart.

Use the size and load range printed by `tools/build.sh` after substantial
changes. The Wide v1 package records its range and entry address in its loader
notes. [v1 loader notes](../../release_v1/DCMOTO_LOAD_v1.txt)

