# Architecture

## Release layouts

Super Sprint MO5 is a single-screen MO5 racing game with eight selectable
circuits, three-lap heats, and one or two humans in a four-car field.
The v1 release packages the Wide build. Its circuits add passing room around
the original routes and extend checkpoints across the added road. The separate Classic
build selects the original maps, palettes, gate geometry, and drone pace.
The assembler includes one set of eight maps per build. [Build commands](../README.md#build)

## Lessons carried from Tutankham

- Keep one LWASM assembly unit until memory pressure justifies linking.
- Treat the MO5 bitmap and color banks explicitly.
- Move actors at pixel resolution and restore only their old footprints.
- Shift masks into eight horizontal phases; address vertical scanlines directly.
- Use fixed-size actor arrays and avoid runtime allocation.
- Keep input normalized above the hardware readers.
- Pace the stock 1 MHz 6809 from the gate-array display window, not a monitor hook.
- Validate speed, input, trails, and color behavior in Theodore and on hardware.

## Track cells and pixel collision

The screen is organized as 40x25 cells because each MO5 bitmap byte represents
eight horizontal pixels. Track storage and restoration use this grid.

Track collision remains pixel-accurate:

1. A 40x22 active track map stores tile identifiers.
2. Every collision tile owns eight bytes, one bit per pixel.
3. A pixel query selects the tile with `(x >> 3, y >> 3)`.
4. It selects a row with `y & 7` and a bit with `x & 7`.
5. Car collision tests all four corners of the 8x8 footprint.

Each circuit encodes one road/grass bit per cell. A packed map occupies
110 bytes and expands to the 880-byte active map. The selector reads the same
packed maps when drawing its previews. The shared mask table also contains two
reserved curve shapes. [Track format](TRACK_FORMAT.md)

## Runtime layers

1. **Platform** — banked video, input, timing, sound, cassette packaging.
2. **Track** — active tile map, collision masks, checkpoints, hazards, starts.
3. **Cars** — fixed-point position, speed, heading, and collision.
4. **Hazards** — per-heat randomized persistent oil and water spills.
5. **AI** — ordered waypoints and local steering for drone cars.
6. **Rules** — ordered checkpoints, laps, ranking, and race completion.
7. **Presentation** — title, countdown, HUD, and results.

After 20 seconds of title inactivity, presentation starts a countdown-free
attract heat on a pseudo-random circuit. The waypoint driver controls all four
cars. A control press, the third finisher, or 500 active updates (20 seconds)
returns the demo to the title.

## Car model

Each car uses:

- unsigned 1/8-pixel fixed-point X and Y
- 16 discrete headings
- signed heading-vector lookup tables scaled to 120% shared driving pace
- acceleration, coasting, braking, and a compact speed cap
- persistent rendering for unchanged zero-speed cars to avoid erase/redraw flicker
- per-slot waypoint targets with straight-line bonuses and a lower fast-section
  threshold for Interlagos
- committed overlapping movement with momentum loss but no bearing change for
  every car-to-car impact
- extended car-to-car non-blocking grace for both impact participants, while
  curbs and other track collision remain solid
- stopped momentum, an inward-facing bearing, and rebound grace from the last
  valid road position for every low-speed track impact
- internal-speed 61-63 flame recovery followed by a separate helicopter
  entering, carrying the car to its per-car centreline point, dropping it, and
  exiting the playfield
- 27 driving steps of ramp airtime
- last-reached safe waypoints plus a non-helicopter centreline recovery
  watchdog for stalled drones
- a short straight, non-colliding coast beyond the final line before stopping

Movement uses signed velocity tables indexed by speed band and heading.
The four collision probes stay at the corners of the axis-aligned footprint.
6809 `mul` instructions scale AI speed and calculate tile and video addresses.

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

Grass cells select among four sparse dot patterns from their coordinates.
Wide uses stronger dot colors on Suzuka, Spa, and Interlagos. Track loading
selects four MO5 attributes for textured grass, road, curbs, and markings.
Every static-cell path reads the active attributes, including oil/water spills,
ramps, and the countdown gantry's rounded corners, so restoration cannot leak
a previous circuit's palette. Three timed surface-feedback slots add tiny black
skid marks during hard high-speed inputs and sand-coloured dust on curb impact.
Expired slots restore their complete static cells, active slots redraw after
old car restoration, and cars draw over the marks. Car slots draw in order
1, 2, 3, 0, then helicopters draw above them. Feedback sharing one of P1’s current video bytes is deferred,
preventing a transient foreground-attribute colour flash.

The countdown gantry is drawn once. Each countdown tick changes only the
foreground color attributes of the single 16x16 lamp turning off; its bitmap,
the housing, and the other lamps are not repainted.

Circuits 7 and 8 use a short airborne timer. A valid ramp approach locks the
launch heading, ignores the crossed route and other cars in flight, and
restores normal collision on landing. Circuit 7 launches north/south over its
horizontal crossing; circuit 8 launches east/west over its blocked gap.

Each heat selects two cells from eight vetted broad-road candidates for its
circuit. Candidate order guarantees the selectable pair is at least 15 cells
apart by Manhattan distance. An evenly randomized combination makes both
spills oil, both water, or one of each. Oil rotates a car's bearing while
preserving speed; water halves speed without changing bearing. Static-cell
restoration reselects each spill's art, so moving cars do not leave holes or
trails in them.

An MO5 color attribute covers eight horizontal pixels. A passing car can
temporarily recolor foreground pixels in the same byte, so draw priority and
static-cell restoration determine which colors appear during an overlap.

## AI and lap rules

Drone cars follow an ordered waypoint loop. The driver uses axis signs and
integer slope thresholds to choose a target heading, steers one step on
alternating driving steps, and adjusts speed toward the segment target.
Wide heats schedule at most one extra drone step on alternate race updates.
Over 20 updates, Cyan gets five extra steps, Green three, and Red two.
Each step uses the usual steering, movement, collision, and ramp checks.
`HumanCount` excludes human slots, so Red gets the boost in solo and uses
standard human controls as P2. The title demo uses the base pace.
[Drone pace and tuning](asm/game/ai.md#pace-control)

Each human driver advances through eight directional gates in order. Two
distinct wrong checkpoints in succession trigger that driver's two-second
warning. An accepted gate resets the sequence. Monaco permits one reverse
recross of an earlier gate on its shared return lane.

Final-lap crossings freeze each finisher’s place. Multiplayer and attract heats end at the third crossing. Solo also ends when P1 finishes. At the 90-second limit, unfinished cars rank by laps, checkpoint progress, and starting-grid slot.

Confirming the results advances the circuit index and returns to circuit
selection, leaving the next circuit highlighted for confirmation or rotation.

Each human has a 16-bit lap clock and provisional best. Completing lap three
qualifies that driver's candidate for the shared circuit record. Attract laps
and unfinished drivers never submit candidates. Eight words hold the records
until restart. The selector and results show `BEST SS:HH` in 0.04-second
steps, or `BEST --:--` before a record exists.

## Timing and audio

The game waits for the gate array's `INITN` active-to-blank transition at
`$A7E7` with monitor interrupts masked. Title and countdown screens follow
the 50 Hz video edge. The race clock, demo budget, warnings, and lap records
use a nominal 25 race updates per second. Actual cadence depends on the work
in each update. An overrun-aware blank wait avoids adding a whole frame when
the update has already crossed into blank. Wide's extra drone step runs
inside the shared race update, before the old car footprints are restored.
The two race-clock glyphs redraw directly on each 25-update second boundary;
position, speed, and lap glyphs retain their cheaper eight-update refresh.
This keeps visible countdown steps uniform without repainting the clock several
times per second.

One-bit audio is state-driven rather than played to completion at each call.
Gameplay queues countdown, start, crash, and finish events; `UpdateSound`
advances one bounded burst per update before the renderer alters the visible
frame. Events outrank ambient feedback, high-speed braking or steering selects
skid noise, and otherwise each moving human car's engine follows its speed
band. When both move, each gets two of the four ambient cycles and P2 uses a
higher pitch. The longest burst is six cycles with a 24-count half-period, about
1.6 ms on the 1 MHz CPU, so audio remains inside the 40 ms active-race cadence.

## Memory contract

The program loads at `$4000`. The stack starts at `$9FFF` and grows downward.
The build rejects a binary reaching the initial `$9800` guard.

The eight packed circuit maps in each build occupy 880 bytes in total. The
loader expands the selected circuit into a separate 880-byte active map.
All cars share the heading masks. Waypoints, checkpoints, and hazards use
per-track lists.
