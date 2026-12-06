;==============================================================================
; Prioritized, non-blocking one-bit race sound
;==============================================================================

InitSound:
        ldd     #$0000
        std     SoundType
SoundOff:
        clra
        sta     SOUND_BUZZER_PORT
        rts

; Event entry points only queue state. UpdateSound advances the cue over later
; frames, so gameplay never waits for a complete tone or melody.
SoundRaceStart:
        lda     #SOUND_TYPE_START
        bra     QueueSound

SoundCountdown:
        lda     #SOUND_TYPE_COUNTDOWN
        bra     QueueSound

SoundFinish:
        lda     #SOUND_TYPE_FINISH
        bra     QueueSound

SoundCrash:
        lda     #SOUND_TYPE_CRASH

; Input A = sound type. Higher numbered event types have higher priority.
QueueSound:
        cmpa    SoundType
        blo     QueueSoundDone
        sta     SoundType
        ; Type values 3..6 become durations 6..12. Their initial pitches are
        ; 22-duration, giving each cue a distinct envelope without a table.
        lsla
        sta     SoundDuration
        nega
        adda    #22
        sta     SoundPitch
QueueSoundDone:
        rts

; Run once per game update while the complete previous frame is still visible.
; Events outrank ambient skid/engine feedback and advance one short burst at a
; time. No path exceeds SOUND_EVENT_CYCLES at SOUND_MAX_DELAY.
UpdateSound:
        tst     SoundDuration
        beq     UpdateSoundAmbient
        lda     SoundType
        cmpa    #SOUND_TYPE_CRASH
        beq     UpdateSoundNoise
        cmpa    #SOUND_TYPE_COUNTDOWN
        beq     UpdateSoundEventReady
        lda     SoundDuration
        bita    #$01
        bne     UpdateSoundEventReady
        dec     SoundPitch
        bra     UpdateSoundEventReady
UpdateSoundNoise:
        lda     SoundDuration
        eora    FrameCounter
        anda    #$0F
        adda    #8
        sta     SoundPitch
UpdateSoundEventReady:
        lda     SoundPitch
        ldb     #SOUND_EVENT_CYCLES
        jsr     SoundTone
        dec     SoundDuration
        bne     UpdateSoundDone
        clr     SoundType
UpdateSoundDone:
        rts

UpdateSoundAmbient:
        lda     GameState
        cmpa    #GAME_STATE_RACE
        bne     UpdateSoundOff
        lda     RacePhase
        cmpa    #RACE_PHASE_ACTIVE
        bne     UpdateSoundOff
        lda     HumanCount
        cmpa    #2
        bne     UpdateSoundFirstOnly
        tst     CarSpeed+1
        beq     UpdateSoundFirstOnly
        tst     CarSpeed
        beq     UpdateSoundSecondOnly

        ; Both cars are moving. Share the four-cycle buzzer budget within
        ; this update so each engine follows its own driver's speed.
        jsr     FirstCarSoundDelay
        ldb     #SOUND_AMBIENT_CYCLES/2
        jsr     SoundTone
        jsr     SecondCarSoundDelay
        ldb     #SOUND_AMBIENT_CYCLES-SOUND_AMBIENT_CYCLES/2
        bra     SoundTone

UpdateSoundFirstOnly:
        tst     CarSpeed
        beq     UpdateSoundOff
        jsr     FirstCarSoundDelay
        bra     UpdateSoundFullBurst
UpdateSoundSecondOnly:
        jsr     SecondCarSoundDelay
UpdateSoundFullBurst:
        ldb     #SOUND_AMBIENT_CYCLES
        bra     SoundTone

FirstCarSoundDelay:
        lda     CarSpeed
        ldb     Dpad_Held
        bra     CarSoundDelay
SecondCarSoundDelay:
        lda     CarSpeed+1
        ldb     PlayerTwoHeld
        jsr     CarSoundDelay
        ; Give P2 a higher register, including at matching road speeds.
        suba    #3
        rts

; A = moving car's speed, B = its held directions. Return delay in A.
CarSoundDelay:
        cmpa    #SKID_MIN_SPEED
        blo     UpdateSoundEngine
        andb    #DPAD_DOWN_MASK+DPAD_LEFT_MASK+DPAD_RIGHT_MASK
        beq     UpdateSoundEngine
        lda     FrameCounter
        anda    #$0F
        adda    #8
        rts
UpdateSoundEngine:
        lsra
        lsra
        lsra
        lsla
        nega
        adda    #SOUND_MAX_DELAY
        rts
UpdateSoundOff:
        jmp     SoundOff

; Input: A = half-period delay, B = full wave cycles. The caller bounds both.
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

SoundType:
        fcb     SOUND_TYPE_NONE
SoundDuration:
        fcb     0
SoundPitch:
        fcb     0
SoundDelay:
        fcb     0
SoundCycles:
        fcb     0
