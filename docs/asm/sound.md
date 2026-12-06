# `src/sound.asm`

[Open the source](../../src/sound.asm)

This is a cooperative, prioritized one-bit sound engine. Event entry points do
not play complete sounds; they queue a small state record. `UpdateSound` emits
one bounded burst per game update.

## State and priority

`SoundType`, `SoundDuration`, and `SoundPitch` describe the active event.
`SoundDelay` and `SoundCycles` are scratch consumed by `SoundTone`. Numeric type
order is priority: finish and crash outrank start/countdown, while ambient skid
and engine are evaluated only when no event duration remains.

`QueueSound` rejects a lower-priority request with `blo`. For event types 3..6,
doubling the type yields durations 6..12; negating that duration and adding 22
derives distinct starting pitches without a lookup table.

## Event envelopes

Countdown keeps a fixed pitch. Start/finish lower the delay on alternating
remaining-duration values, which raises pitch. Crash derives a changing delay
from duration XOR frame counter, creating rough noise. When duration reaches
zero, the type is cleared and ambient feedback can resume.

## Ambient feedback

A moving car uses all four ambient cycles when it is the only audible engine.
In a two-player heat with both cars moving, each gets two cycles per update.
Attract mode uses car zero for its ambient engine.
Each driver's speed sets the engine pitch, and their steering or braking at
or above `SKID_MIN_SPEED` selects tire noise. P2 uses a half-period three
delay counts shorter so the engines remain distinct at equal speeds.

## `SoundTone`

The routine writes bit 0 high, busy-waits for one half-period, writes low, waits
again, and repeats for a bounded cycle count. This is still blocking at the
micro level, but only for one short burst (about 1.6 ms worst case), never for
an entire melody. The port is left low.

Because timing is software-generated, pitch depends on CPU clock and loop
cycles. Increasing cycles or delay affects frame budget as well as timbre; the
build validator enforces the current ceiling.

