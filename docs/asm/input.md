# `src/input.asm`

[Open the source](../../src/input.asm)

Each device supplies a direction byte and an action byte. P1 has read, held,
and newly pressed pairs. P2 has separate held and newly pressed pairs. The
mode selects the device or keyboard layout for each driver.

## Initialization

`InitJoypadPia` temporarily selects the PIA data-direction registers, configures
the joystick ports as inputs, then restores data-register access. `InitInput`
clears all five input pairs with `std`.

## Per-update normalization

`ReadDevices` samples both joystick ports and both keyboard layouts. `ReadInput` routes a direction/action pair to each human driver according to the selected mode. The circuit selector combines independent press edges from both players. A held control advances the selector once, and the other player can still press the same control.

```text
press = current AND (previous XOR current)
```

This produces one update of `Press` when a control changes from released to
held, while `Held` remains set for continuous throttle or steering.

The labels `Input_Read`/`Dpad_Read`, `Input_Held`/`Dpad_Held`, and
`Input_Press`/`Dpad_Press` intentionally alias the first byte of each word.
The following action label names the second byte. This lets `ldd/std` update a
direction/action pair together.

## Hardware readers

Joystick signals are active-low, hence `coma`; only relevant bits survive the
masks. Fire is normalized into the throttle action.

The keyboard is a matrix. A selector is written to `$A7C1`, the port is sampled
twice to let the matrix settle, and bit 7 is tested as active-low. Shared keyboard mode maps Z and cursor Up to the respective drivers’ throttle actions. Solo combines the letter and cursor layouts and uses Space for throttle. T returns to selection.

## Pitfalls and extension points

- Preserve edge computation order: it needs both old held and new read values.
- Add actions to both bytes/masks and every state that interprets them.
- Keyboard and sound share `$A7C1`; sound bursts must finish before the next
  selector scan.
- `ReadKeyboardSelector` returns its answer in Z, not in a normalized byte.
- Simultaneous steering and acceleration on a physical keyboard depend on matrix rollover.

