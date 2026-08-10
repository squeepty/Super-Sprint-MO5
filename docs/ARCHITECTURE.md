# Architecture

## Product target

The target is an MO5-native single-screen racing game with the recognizable
rhythm of *Super Sprint*: compact tracks, four cars, short multi-lap heats,
and drone opponents.

The implemented release is one human car, three drones, eight selectable
tracks, four laps, and digital steering. It is a clean-room adaptation rather
than cycle-accurate arcade emulation.

## Lessons carried from Tutankham

- Keep one LWASM assembly unit until memory pressure justifies linking.
- Treat the MO5 bitmap and color banks explicitly.
- Move actors at pixel resolution and restore only their old footprints.
- Shift masks into eight horizontal phases; address vertical scanlines directly.
- Use fixed-size actor arrays and avoid runtime allocation.
- Keep input normalized above the hardware readers.
- Pace the stock 1 MHz 6809 with measured timing, not a monitor hook.
- Validate speed, input, trails, and color behavior in Theodore and on hardware.

## Critical departure: collision is not cell-based

The screen is organized as 40x25 cells because each MO5 bitmap byte represents
eight horizontal pixels. That is a storage and redraw grid only.

Track collision remains pixel-accurate:

1. A 40x22 active track map stores tile identifiers.
2. Every collision tile owns eight bytes, one bit per pixel.
3. A pixel query selects the tile with `(x >> 3, y >> 3)`.
4. It selects a row with `y & 7` and a bit with `x & 7`.
5. Car collision tests all four corners of the 8x8 footprint.

Curves can therefore cross an 8x8 tile at any pixel. A full 320x176 collision
plane would cost 7040 bytes; the tiled mask representation costs a 880-byte
active map plus a small shared mask library.

## Runtime layers

1. **Platform** — banked video, input, timing, sound, cassette packaging.
2. **Track** — active tile map, collision masks, checkpoints, hazards, starts.
3. **Cars** — fixed-point position, speed, heading, and collision.
4. **Hazards** — per-heat randomized persistent oil spills.
5. **AI** — ordered waypoints and local steering for drone cars.
6. **Rules** — ordered checkpoints, laps, ranking, and race completion.
7. **Presentation** — title, countdown, HUD, and results.

After 20 seconds of title inactivity, presentation starts a countdown-free
attract heat on a pseudo-random circuit. The waypoint driver controls all four
cars, and the demo returns to the title on the first finisher, user input, or
its 20-second play limit.

## Car model

Each car uses:

- unsigned 1/8-pixel fixed-point X and Y
- 16 discrete headings
- signed heading-vector lookup tables scaled to 120% shared driving pace
- acceleration, coasting, braking, and a compact speed cap
- persistent rendering for unchanged zero-speed cars to avoid erase/redraw flicker
- a 90% waypoint-speed scale applied only to the first drone
- committed overlapping movement with momentum loss but no bearing change for
  every car-to-car impact
- extended car-to-car non-blocking grace for both impact participants, while
  curbs and other track collision remain solid
- stopped momentum, an inward-facing bearing, and rebound grace from the last
  valid road position for every low-speed track impact
- speed-band-7 flame recovery followed by a separate helicopter entering,
  carrying the car to its per-car centreline point, dropping it, and exiting
  the playfield
- 27-frame ramp airtime recalibrated for the 120% movement vectors
- last-reached safe waypoints plus a non-helicopter centreline recovery
  watchdog for stalled drones
- a short straight, non-colliding coast beyond the final line before stopping

Multiplication, division, and trigonometry stay out of the frame loop. Tables
and shifts provide direction vectors and rotated collision-probe offsets.

## Rendering

Cars use 8x8 masks with 16 headings. Each row is shifted at draw time into two
bytes, allowing eight horizontal phases and smooth crossing of MO5 video-byte
boundaries. The mask data is shared by all cars; the color attribute selects
each competitor's color.

Each moving car follows an update/restore/draw pipeline. Control, AI, and
collision work runs while the previous frame remains visible. Restoration then
redraws every static track tile touched by the old footprint immediately before
cars are redrawn in stable priority order, keeping the unavoidable single-buffer
blank interval short.

The countdown gantry is drawn once. Each countdown tick changes only the
foreground color attributes of the single 16x16 lamp turning off; its bitmap,
the housing, and the other lamps are not repainted.

Circuits 7 and 8 use a short airborne timer. A valid ramp approach locks the
launch heading, ignores the crossed route and other cars in flight, and
restores normal collision on landing. Circuit 7 launches north/south over its
horizontal crossing; circuit 8 launches east/west over its blocked gap.

Each heat selects two distinct cells from eight vetted broad-road candidates
for its circuit. Both receive persistent oil spills, which rotate a car's
bearing while preserving speed. Static-cell restoration reselects the spills,
so moving cars do not leave holes or trails in them.

The major visual risk is the MO5 color plane: an attribute covers eight
horizontal pixels. A car can temporarily recolor track pixels in the same byte.
The art direction should use restrained track colors and verify representative
curves before content production.

## AI and lap rules

Drone cars follow a compact ordered waypoint loop. Every update computes the
closest of 16 direction vectors toward the live target, turns through the same
16-heading state as the player, and adjusts speed for the segment.

Eight ordered checkpoint gates per circuit validate laps. Crossing the finish
line only counts after all required gates were crossed in order; post-merge
sentinels report a missed branch before the next long track leg.

## Timing and scope guard

The game uses a calibrated busy-wait on the stock 1 MHz MO5. Static-cell
restoration bounds the moving-object redraw cost to the old car footprints.

Moving gates, shortcuts, poppers, and upgrades remain outside this release.

## Memory contract

The program loads at `$4000`. The stack starts at `$9FFF` and grows downward.
The build rejects a binary reaching the initial `$9800` guard.

Track content should be compressed at rest and expanded into one 880-byte active
map. Rotated car masks are shared across all car colors. Waypoints, checkpoints,
and hazards are compact per-track lists.
