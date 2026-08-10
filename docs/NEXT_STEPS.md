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
- added speed-band-7 flame bursts and animated helicopter recovery to verified
  centreline landing points
- added speed, lap, and position HUD values
- aligned MONZA's upper checkpoint with the full legal outer racing line

## Complete: four-car heat

- four active cars with player-last draw priority and momentum-loss field impacts
- compact per-circuit racing lines, including a denser 32-point twin-lobes
  route, with three independently paced drivers
- per-circuit ordered directional checkpoints, finish gates, and wrong-way warning
- drone and player lap progression with live ranking
- four-lap race, results, and next-circuit flow
- title circuit selection, starting grid, countdown, HUD, and one-bit cues
- timed title attract mode with random circuit selection and four AI cars
- vertical and horizontal bidirectional ramp launches with airborne rendering
  and direction-aware crossing collision
- per-heat randomized persistent oil spills

## Possible fidelity extensions

- richer track decorations and additional hazards
- acceleration, top-speed, and traction upgrades
- poppers and moving gates
- shortcuts and alternate-route checkpoint handling
- additional simultaneous human inputs
- high-score initials
