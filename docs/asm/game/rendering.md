# `src/game/rendering.asm`

[Open the source](../../../src/game/rendering.asm)

This module draws every presentation and race screen: title animation and mode selection, circuit
selector, track, HUD, countdown gantry, results, surface effects, cars, and
helicopters. Its race renderer is designed around the MO5's single visible
framebuffer and separate bitmap/color planes. There is no off-screen frame to
swap, so moving objects are erased by reconstructing the static scene beneath
them.

## Platform model

The bitmap is 40 bytes wide by 200 scanlines. One byte represents eight
horizontal pixels. A matching address in the color plane supplies the
foreground/background attribute for those bits. The system port selects which
plane CPU reads and writes reach.

Consequences visible throughout this file are:

- X pixel positions have a byte column and a 0..7 phase.
- An unaligned 8-pixel sprite can touch two adjacent video bytes.
- Bitmap and color writes are separate passes.
- A color write affects all set pixels represented by that byte.
- Helpers often finish by reselecting the bitmap plane as the common default.

The lower-level plane selection, address calculation, text, and 8x8 cell
routines live in `video.asm`.

## Presentation screens

`DrawTitleScreen` clears the display, adds checker bands and text, then
initializes four decorative racers. Their positions use the same 1/8-pixel
format as race cars, but title motion is westbound and deliberately simple.

`UpdateTitleCars` updates only two cars per video frame: cars 0/2 on one phase
and 1/3 on the other. It erases both cars sharing the active title row before
drawing either. That ordering prevents one car's erasure from cutting a hole
in another during an overtake, and the phased workload fits before the beam
reaches the row.

`AdvanceTitleCar` periodically derives a target speed from the running LFSR,
eases toward it, and wraps at the left edge. The title sprite code is a smaller
version of the race sprite shifter and is useful to study first.

## Circuit selector

The selector displays all eight authored 40x22 maps for the selected build.
`DrawTrackSelectionMini`
expands four packed cells into one bitmap byte, with each logical road bit doubled
horizontally; each source row is also written to two scanlines. The result is an
exact 80x44 structural preview, not separate hand-drawn artwork.

`ExpandMiniNibble` doubles each road bit through the nibble lookup table.
The initial screen builds every preview, but changing selection only recolors
the previous and next preview/label and redraws the current details. Avoiding
eight bitmap rebuilds makes input feel immediate.

The current circuit area prints the name, formats its best lap immediately
below it, and draws a doubled 16x16 car pointing in a circuit-specific heading.
`DoubleBitNibbles` expands each four-bit half of a car row to eight bits without
a per-pixel loop.

## Race scaffold and layer order

`DrawRaceScaffold` builds the static race view in this order:

```text
clear -> base track -> finish -> arrows/features/obstacles
      -> HUD/status -> cars -> countdown overlay
```

Attract mode omits the countdown overlay. During play, static construction is
normally done once. Later erasure calls reconstruct only cells touched by a
moving object.

The order is a compositing contract. If a new static feature can be covered by
a car, it must be supported both by the initial full draw and by
`DrawStaticTrackCell`; otherwise the feature will disappear the first time a
car crosses it.

## Building visible road from collision data

`DrawTrack` visits the 40x22 `ActiveTrackMap`. Grass cells select one of four
sparse texture patterns. Road cells call `BuildRoadTile`, which starts with an
empty eight-byte mask, checks the four neighboring collision cells, and ORs in
the corresponding curb patterns wherever the neighbor is grass or the map
edge.

This makes the visible curb derive from the same road/grass topology used by
physics. `OrTrackTilePattern` also selects the curb color. A road cell with no
grass neighbor remains plain road; a corner naturally combines two masks.

The current packed maps select full road or grass cells.
`TrackCollisionTiles` also contains two reserved pixel-shaped curve masks. If curve-mask authoring is
extended, this builder and the minimap need corresponding visual rules so
rendered asphalt and drivable pixels continue to agree.

`SelectGrassPattern` chooses the dot pattern from the cell coordinates and
uses the circuit's active grass attribute. The same code runs during the
initial draw and restoration, so an erased footprint recreates the same dot
and color.

## Static overlays

Finish-line coordinates, two direction arrows, and ramp silhouettes are
circuit data. Obstacles are drawn last among track details so their oil/water
art appears above the base surface. Ramp routines repaint the authored cells
after road because elevation needs its own silhouettes and colors.

`DrawStaticTrackCell` is the single-cell scene compositor used during moving
object erasure. Given a track-local cell column and row, it resolves overlays
in priority order: elevation feature, obstacle, finish, arrows, then ordinary
road or grass. Centralizing that decision is what makes single-buffer
restoration reliable.

When adding a feature, update both the full-screen detail pass and this cell
query, and decide its priority relative to finish marks, arrows, and obstacles.

## HUD, status, and lap records

The HUD occupies the first two text rows. `RefreshRaceHudValues` edits glyphs
in two prepared text buffers. Solo shows P1’s position and speed band.
Multiplayer uses those fields for P1’s and P2’s positions in their car colors.
Both layouts show the race clock and the four lap values. `FormatRaceLapGlyph` presents completed-lap state as the
human-friendly active lap 1..3, saturating a finished car at 3.

Position, speed, and laps redraw only every eight race updates. The clock has a
separate `UpdateRaceHudTime` path called on the exact 25-update second boundary.
This prevents a nominal one-second countdown from appearing in uneven 24/32
update steps just because it waited for the general HUD cadence.

The second HUD row uses the real Formula-style car mask and per-car colors as
legend icons. The final text row is shared by circuit name, countdown words,
wrong-direction warnings, and results.

`FormatSelectedLapRecord` converts a 16-bit 25 Hz tick count into `BEST SS:HH`
with repeated subtraction. The race is capped below 100 seconds, so two
seconds digits suffice. A zero word becomes the no-record text. Repeated
subtraction is compact and acceptable here because formatting occurs on a
screen transition, not every update.

## Countdown gantry

`DrawRaceStartSignal` draws an 80x32 black panel from ordinary cell operations,
adds masked rounded corners, and paints three 16x16 lamps. At a countdown
transition, `UpdateRaceStartLightColor` changes only the relevant color-plane
attributes; the circle bitmap and panel are left untouched.

`EraseRaceStartSignal` restores every covered track cell before moving cars
are drawn again. This is another example of restoration instead of keeping a
saved background. The flow code controls timing; rendering only interprets the
lamp mask and status text.

## Why erase before drawing

`EraseCars` visits slots 1, 2, 3, then 0, then any helicopter footprints. An
unchanged stationary car can keep its pixels during restoration. `DrawCars`
draws the cars in the same order, giving P1 priority over P2 and the drones. The general active
race sequence is therefore:

```text
complete old frame remains visible while logic runs
    -> restore every old moving footprint
    -> update/redraw surface feedback
    -> draw slots 1, 2, 3 (slot 1 is P2 in multiplayer)
    -> draw slot 0
    -> draw helicopters
```

Separating the complete erase set from the draw set prevents one object's old
background restoration from deleting another object's newly drawn pixels.
Doing the two phases adjacent in time limits visible single-buffer flicker.

The renderer stores each object's actual previous screen footprint, not merely
its current physics coordinate. That distinction matters for unaligned
sprites, airborne vertical offsets, and helicopter motion.

## Phased 8x8 car sprites

Car art contains eight rows for each of 16 headings. After converting fixed
position to integer pixels, the renderer derives:

- byte column = X divided by eight;
- phase = X modulo eight;
- screen row = track origin plus the rendered Y coordinate.

The bitmap pass ORs both shifted fragments into the screen. At phase zero
the right fragment is empty. The color pass preserves the background nibble
and writes the foreground in one byte at phase zero or two bytes otherwise,
even on rows where a fragment has no set pixels.

Normal cars choose a heading mask and per-car color. The initial crash phase selects flame
art. An airtime-derived screen offset shifts a jumping car left on Singapore
or up on Zandvoort while physics continues along the ground-plane route. This keeps presentation Z
separate from track-space collision.

The bitmap is written as a mask rather than an opaque rectangle, letting the
background remain visible around the silhouette. Nevertheless, the associated
attribute byte is coarse, so overlapping colored objects need carefully
chosen draw priority.

## Helicopters

Helicopters have their own fixed-point position arrays, draw footprints, and
sprite routines. They are drawn after cars so the aircraft can appear above
the disabled or carried car. Animation phase selects between helicopter masks
without changing the crash state machine in physics.

Keeping aircraft restoration separate also allows the car beneath to remain a
normal moving/static participant in the compositor. Physics decides where the
helicopter and car are; rendering only applies the carry offset and layer
order.

## Skid and dust feedback

There are three short-lived surface-feedback slots. Each slot records position,
kind, and timer. `UpdateSurfaceFeedback` first expires/restores old marks, asks
whether a new mark should spawn behind car zero, then redraws active slots before cars.

Curb dust has priority over ordinary skid marks. High-speed braking or sharp
steering emits spaced skid feedback. The tiny marks occupy only two scanlines,
but erasure restores the complete underlying cell so road texture and overlays
remain correct.

Color attributes create a subtle hazard: even a bitmap mark beside the player
can share its video byte and recolor player pixels. `SurfaceFeedbackOverlapsPlayer`
therefore checks byte-span overlap, which is intentionally stricter than pixel
overlap, and suppresses unsafe attribute writes.

## Shared scratch and non-reentrancy

The renderer uses global fields including `RenderColumn`, `RenderRow`,
`RenderAddress`, `RenderPhase`, `DrawCellColor`, footprint bounds, minimap
scratch, and `TrackTileScratch`. Calls freely overwrite them. It is not safe to
invoke a renderer recursively or assume a value survives a helper unless the
caller stores it explicitly.

Plane state is another implicit return value. Most public paths restore the
bitmap plane, but when inserting an early return, confirm which bank is active.
A routine that accidentally leaves the color plane selected can turn the next
sprite write into a screen-wide color artifact rather than obvious bad pixels.

## Safe extension strategy

For any new visible race object, answer four questions:

1. Is it static or moving?
2. What exact bitmap bytes and rows can it cover at every X phase?
3. How will those bytes be restored after it moves or disappears?
4. Where does it sit in the draw-priority order?

Prefer deterministic reconstruction for static scenery and a saved footprint
for moving sprites. Keep erase and draw phases adjacent, restore the default
video plane at public exits, and budget work against the 1 MHz CPU. Visual tests
should include X phases 0..7, both screen edges, overlapping cars, ramps,
obstacles, crash/flame/helicopter states, and effect marks crossing road detail.
