;==============================================================================
; Minimal one-bit race sound foundation
;==============================================================================

InitSound:
SoundOff:
        pshs    a
        clra
        sta     SOUND_BUZZER_PORT
        puls    a
        rts

SoundRaceStart:
        pshs    a,b
        lda     #16
        ldb     #5
        jsr     SoundTone
        lda     #10
        ldb     #5
        jsr     SoundTone
        lda     #6
        ldb     #8
        jsr     SoundTone
        jsr     SoundOff
        puls    a,b
        rts

SoundCountdown:
        pshs    a,b
        lda     #14
        ldb     #4
        jsr     SoundTone
        jsr     SoundOff
        puls    a,b
        rts

SoundFinish:
        pshs    a,b
        lda     #12
        ldb     #5
        jsr     SoundTone
        lda     #8
        ldb     #6
        jsr     SoundTone
        lda     #5
        ldb     #10
        jsr     SoundTone
        jsr     SoundOff
        puls    a,b
        rts

SoundCrash:
        pshs    a,b
        lda     #8
        ldb     #8
        jsr     SoundTone
        lda     #20
        ldb     #6
        jsr     SoundTone
        jsr     SoundOff
        puls    a,b
        rts

; Input: A = half-period delay, B = full wave cycles.
SoundTone:
        sta     SoundDelay
        stb     SoundCycles
SoundToneLoop:
        lda     #SOUND_BUZZER_BIT
        sta     SOUND_BUZZER_PORT
        ldb     SoundDelay
SoundToneHigh:
        decb
        bne     SoundToneHigh
        clra
        sta     SOUND_BUZZER_PORT
        ldb     SoundDelay
SoundToneLow:
        decb
        bne     SoundToneLow
        dec     SoundCycles
        bne     SoundToneLoop
        rts

SoundDelay:
        fcb     0
SoundCycles:
        fcb     0
