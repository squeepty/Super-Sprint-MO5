;==============================================================================
; MO5 deterministic frame-timing foundation
;==============================================================================

WaitFrame:
        ldx     #FRAME_DELAY_OUTER
WaitFrameOuter:
        ldy     #FRAME_DELAY_INNER
WaitFrameInner:
        leay    -1,y
        bne     WaitFrameInner
        leax    -1,x
        bne     WaitFrameOuter
        rts

