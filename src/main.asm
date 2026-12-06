;==============================================================================
; Super Sprint MO5
;==============================================================================

        include "constants.asm"
        include "memory.asm"

        org     PROGRAM_ORIGIN

Start:
        ; Frame pacing polls the gate-array display window directly, so monitor
        ; IRQ/FIRQ handlers remain masked and cannot mutate game state.
        orcc    #$50
        lds     #STACK_TOP

        ; System PIA port A bits 1-4 select the border. Color zero is black.
        lda     VIDEO_BANK_SELECT
        anda    #$E1
        sta     VIDEO_BANK_SELECT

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
