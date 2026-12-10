# `src/game.asm`

[Open the source](../../src/game.asm)

`game.asm` is an include manifest, not an executable module. It groups the game
layer beneath the platform files included by `main.asm`.

The game modules appear in the following assembly order.

1. `state.asm` reserves mutable storage.
2. `data.asm` defines strings, tables, and sprites, and includes the packed maps for the selected build.
3. `track.asm` resolves a circuit and exposes pixel collision.
4. `obstacles.asm` adds spills to world selection and physics.
5. `physics.asm` implements movement and rules.
6. `ai.asm` drives the slots from `HumanCount` through car 3 and schedules Wide's extra drone steps.
7. `rendering.asm` draws every screen and restores moving footprints.
8. `flow.asm` orchestrates all of them.

Since LWASM assembles one unit, this is organizational modularity rather than
link-time encapsulation. All labels remain global. The benefit is human-scale
source files and deliberate binary ordering; the cost is that accidental label
collisions and undocumented scratch sharing are possible.

When adding a game module, place state/data before routines that use them and
put orchestration after the routines it calls. Also update this guide index so
the conceptual architecture stays synchronized with include order.

