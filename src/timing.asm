;==============================================================================
; MO5 video-synchronised frame pacing
;==============================================================================

; INITN is high while the gate array scans the 200-line active display and low
; during vertical blank. Lightweight screens wait for a complete active/blank
; edge. Active racing is different: its update is longer than the trailing
; blank interval, so finding INITN already low means the update crossed a video
; frame and must not wait through another one. This prevents a small overrun
; from turning a 20-25 ms update into a 40 ms update.
WaitFrame:
        lda     GameState
        cmpa    #GAME_STATE_RACE
        bne     WaitFrameActive
        lda     RacePhase
        cmpa    #RACE_PHASE_ACTIVE
        beq     WaitFrameBlank

WaitFrameActive:
        lda     GATE_ARRAY_FRAME_STATUS
        bita    #GATE_ARRAY_ACTIVE_MASK
        beq     WaitFrameActive
WaitFrameBlank:
        lda     GATE_ARRAY_FRAME_STATUS
        bita    #GATE_ARRAY_ACTIVE_MASK
        bne     WaitFrameBlank
        rts
