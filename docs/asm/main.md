# `src/main.asm`

[Open the source](../../src/main.asm)

`main.asm` is the root assembly unit. It establishes the machine state, calls
the three subsystem initializers, and then repeats a two-call main loop forever.

## Assembly order

`constants.asm` and `memory.asm` are included before `org $4000`. Constants do
not emit bytes; the memory file documents the contract. Executable/data files
are included after `MainLoop`, ending with `game.asm`. Because this is a single
translation unit, later files may reference labels defined earlier and earlier
code may reference forward labels resolved by LWASM.

The include order is also the binary layout. Moving a large include changes
every following address and can affect short-branch range. The build map is the
authoritative address inventory.

## Boot sequence

`Start` prepares the MO5 and its subsystems in this order.

1. `orcc #$50` masks IRQ and FIRQ. The game does not rely on monitor interrupt
   handlers, which might alter registers or timing unexpectedly.
2. `lds #STACK_TOP` gives the hardware stack a known starting address.
3. Reading `VIDEO_BANK_SELECT`, masking with `$E1`, and writing it back clears
   the four border-color bits to black while preserving the video-bank bit.
4. `InitSound` leaves the one-bit output low and clears sound event state.
5. `InitInput` configures the joystick PIAs and clears normalized input, then
   `InitGame` initializes the state machine and draws the title.

The order matters. Drawing may use platform state, and the first input update
assumes its held/press words have already been initialized.

## Permanent loop

```asm
MainLoop:
        jsr     WaitFrame
        jsr     RunGameFrame
        bra     MainLoop
```

`WaitFrame` is the pacing boundary; `RunGameFrame` is the dispatcher. The
unconditional `bra` is cheaper and clearer than returning to firmware. There
is no exit path: transitions change `GameState`, not the outer loop.

## Learning points

- A bare-metal program must initialize the stack before its first `jsr`.
- Masking interrupts makes timing deterministic but means every service—input,
  sound, clocks, animation—must be advanced cooperatively.
- The smallest useful main loop delegates policy. Screen/race details live in
  `flow.asm`, while this file remains stable.
- `end Start` tells the assembler/packager which label is the execution entry.

When adding a subsystem, prefer an initializer plus an update routine called
from the appropriate game-state path. Avoid placing variable-cost work directly
in `MainLoop`, where it would affect every screen.

