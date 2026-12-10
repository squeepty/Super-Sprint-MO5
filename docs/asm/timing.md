# `src/timing.asm`

[Open the source](../../src/timing.asm)

`timing.asm` synchronizes updates to the MO5 gate array rather than using a
calibrated delay loop. `INITN` at `$A7E7` is high during active display and low
during vertical blank.

## `WaitFrame`

Lightweight states first wait until active display and then wait for blank.
This guarantees a complete active-to-blank edge and produces the 50 Hz cadence
used by presentation and the 3-2-1 countdown.

An active race takes longer than the trailing blank interval. Its path jumps
directly to `WaitFrameBlank`: if the previous update already crossed into
blank, the test returns immediately. The race clock and lap records use 25
updates per second as their time base. The display cadence still depends on
the cost of each update.

Wide gives at most one computer opponent an extra step on an update. It runs
that step before the regular erase and draw pass, with the same race-clock
tick. The ramp and collision timers advance on the extra movement step.

## Why polling is acceptable here

Interrupts are masked in `main.asm`, so a short polling loop gives predictable
register ownership and frame phase. The cost is busy CPU time and the need to
derive every clock from the correct update domain.

## Branch semantics

`bita #GATE_ARRAY_ACTIVE_MASK` updates condition flags without altering `A`.
`beq` means the bit was clear (blank); `bne` means active scan. The two loops
look similar but wait for opposite phases.

The build runs `tools/validate-frame-timing.mjs` to check the polling path,
clock constants, clock redraw, and sound budget. Measuring elapsed time for a
changed frame loop requires an emulator or hardware capture.

