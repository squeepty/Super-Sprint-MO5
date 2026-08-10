;==============================================================================
; Memory contract
;==============================================================================
;
; $0000-$1F3F  banked MO5 bitmap or color plane
; $4000-...    code, read-only data, writable game state
; $9800        initial build-time stack guard
; $9FFF down   hardware stack
;
; The active track map consumes 880 bytes. Track definitions will remain
; compressed until selected. The build script reports the exact binary range.

