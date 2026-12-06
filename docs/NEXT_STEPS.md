# Implementation status

## Complete: pixel driving

- authored eight compact full-screen circuits
- added 16 headings and eight horizontal phases for each 8x8 car
- implemented 1/8-pixel acceleration, steering, coasting, and braking
- tested four footprint corners against `ProbeTrackPixel`
- restored every static tile touched by an old car footprint
- added committed overlapping movement and momentum loss without bearing changes
  for every car-to-car contact
- added low-speed wall rollback with stopped momentum, inward-facing recovery,
  and rebound grace
- added internal-speed 61-63 flame bursts and animated helicopter recovery to
  verified centreline landing points
- added speed, lap, and position HUD values
- aligned MONZA's upper checkpoint with the full legal outer racing line

## Complete: four-car heat

- four active cars with yellow car drawn last among the cars and momentum-loss field impacts
- compact per-circuit racing lines, including a denser 32-point twin-lobes
  route, with three independently paced drivers
- per-circuit ordered directional checkpoints, finish gates, and wrong-way warning
- drone and player lap progression with live ranking
- solo and two-player three-lap races ending on the third finisher or a solo player finish, with results returning to the selector on the next circuit
- one in-session record per circuit, displayed in 0.04-second steps on selection and results
- title selection for solo, two joysticks, joystick and keyboard, or two keyboard layouts
- packed track previews, starting grid, countdown, and mode-specific HUD
- separate checkpoint state and wrong-way warnings for each human driver
- non-blocking prioritized audio with distinct P1 and P2 engine pitches, skid noise,
  and multi-update countdown, start, crash, and finish cues
- timed title attract mode with random circuit selection and four AI cars
- vertical and horizontal bidirectional ramp launches with airborne rendering
  and direction-aware crossing collision
- two well-separated randomized oil/water spills per heat, with oil/oil,
  water/water, and mixed combinations

## Multiplayer lap records

Each driver keeps their fastest lap in the heat. When a driver finishes lap
three, their time sets the circuit record if the record is empty or slower.
The lap-record validator checks both comparisons and covers either finish order.

## Possible fidelity extensions

- richer track decorations and additional hazards
- acceleration, top-speed, and traction upgrades
- poppers and moving gates
- shortcuts and alternate-route checkpoint handling
- three- or four-player controls
- high-score initials
