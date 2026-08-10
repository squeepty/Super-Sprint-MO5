;==============================================================================
; Super Sprint MO5
;==============================================================================

        include "constants.asm"
        include "memory.asm"

        org     PROGRAM_ORIGIN

Start:
        ; The measured busy-wait owns frame pacing; monitor interrupts remain
        ; masked until a hardware-timed replacement is proven on a real MO5.
        orcc    #$50
        lds     #STACK_TOP

        jsr     InitSound
        jsr     InitInput
        jsr     InitGame

MainLoop:
        jsr     WaitFrame
        jsr     RunGameFrame
        bra     MainLoop

        include "video.asm"
        include "input.asm"
        include "sound.asm"
        include "timing.asm"
        include "game.asm"

        end     Start
