;==============================================================================
; Title, countdown, race, and result flow
;==============================================================================

InitGame:
        clr     FrameCounter
        clr     GameState
        clr     TrackIndex
        clr     AttractMode
        clr     TitleIdleFrames
        clr     TitleIdleFrames+1
        clr     AttractPlayFrames
        clr     AttractPlayFrames+1
        lda     #$A5
        sta     AttractRandom
        jmp     DrawTitleScreen

RunGameFrame:
        inc     FrameCounter
        jsr     AdvanceAttractRandom
        jsr     ReadInput
        lda     GameState
        cmpa    #GAME_STATE_RACE
        lbeq    RunRaceFrame
        cmpa    #GAME_STATE_RESULTS
        lbeq    RunResultsFrame
        cmpa    #GAME_STATE_TRACK_SELECT
        lbeq    RunTrackSelectFrame

RunTitleFrame:
        jsr     UpdateTitleCars
        ; Any held control keeps the title active and resets its idle clock.
        lda     Dpad_Held
        ora     Action_Held
        beq     RunTitleIdle
        clr     TitleIdleFrames
        clr     TitleIdleFrames+1

RunTitleCheckStart:
        lda     Action_Press
        bita    #ACTION_THROTTLE_MASK
        lbeq    RunGameFrameDone
        clr     AttractMode
        lda     #GAME_STATE_TRACK_SELECT
        sta     GameState
        jsr     DrawTrackSelectionScreen
        lbra    RunGameFrameDone

RunTitleIdle:
        ldd     TitleIdleFrames
        addd    #1
        std     TitleIdleFrames
        cmpd    #ATTRACT_IDLE_FRAMES
        lblo    RunGameFrameDone
        jsr     StartAttractRace
        lbra    RunGameFrameDone

RunTrackSelectFrame:
        lda     Dpad_Press
        bita    #DPAD_LEFT_MASK
        bne     RunTrackSelectPreviousCircuit
        bita    #DPAD_UP_MASK
        bne     RunTrackSelectPreviousCircuit
        bita    #DPAD_RIGHT_MASK
        bne     RunTrackSelectNextCircuit
        bita    #DPAD_DOWN_MASK
        bne     RunTrackSelectNextCircuit

        lda     Action_Press
        bita    #ACTION_THROTTLE_MASK
        lbeq    RunGameFrameDone
        clr     AttractMode
        jsr     StartNewRace
        lbra    RunGameFrameDone

RunTrackSelectPreviousCircuit:
        lda     TrackIndex
        sta     MiniTrackIndex
        ldb     TrackIndex
        ldx     #TrackSelectCounterClockwise
        lda     b,x
        sta     TrackIndex
        bra     RunTrackSelectCircuitChanged

RunTrackSelectNextCircuit:
        lda     TrackIndex
        sta     MiniTrackIndex
        ldb     TrackIndex
        ldx     #TrackSelectClockwise
        lda     b,x
        sta     TrackIndex
RunTrackSelectCircuitChanged:
        jsr     DrawTrackSelectionChange
        jsr     SoundCountdown
        lbra    RunGameFrameDone

StartNewRace:
        lda     #GAME_STATE_RACE
        sta     GameState
        jsr     LoadSelectedTrack
        jsr     InitRacePhysics
        jsr     InitDroneAI
        jsr     InitRaceObstacles
        jmp     DrawRaceScreen

; Choose a pseudo-random circuit, skip the countdown, and let waypoint AI
; control all four cars for one short attract-mode heat.
StartAttractRace:
        lda     AttractRandom
        eora    FrameCounter
StartAttractPickCircuit:
        cmpa    #CIRCUIT_COUNT
        blo     StartAttractCircuitReady
        suba    #CIRCUIT_COUNT
        bra     StartAttractPickCircuit
StartAttractCircuitReady:
        sta     TrackIndex
        lda     #1
        sta     AttractMode
        ldd     #ATTRACT_PLAY_FRAMES
        std     AttractPlayFrames
        jsr     StartNewRace
        lda     #RACE_PHASE_ACTIVE
        sta     RacePhase
        clr     RaceCountdown
        clr     RaceStatusTimer
        ldu     #StatusAttractText
        jsr     DrawRaceStatus
        rts

RunRaceFrame:
        ; T is a dedicated race-only escape. Test its press edge before the
        ; phase logic so it also works during the countdown and finish frame.
        lda     Action_Press
        bita    #ACTION_QUIT_MASK
        lbne    ReturnToTitle

        ; A control press immediately returns an unattended demo to the title.
        tst     AttractMode
        beq     RunRaceCheckPhase
        lda     Dpad_Press
        ora     Action_Press
        lbne    ReturnToTitle

RunRaceCheckPhase:
        lda     RacePhase
        cmpa    #RACE_PHASE_COUNTDOWN
        lbeq    RunCountdownFrame
        cmpa    #RACE_PHASE_ACTIVE
        bne     RunRaceFinished

        ; Keep the previous frame visible while the comparatively expensive
        ; control, AI, and collision work runs.  Only expose the restored
        ; track for the short, adjacent erase/draw handoff.
        jsr     UpdatePlayerControls
        jsr     UpdateDroneAI
        jsr     UpdateRacePhysics
        jsr     EraseCars
        jsr     DrawCars
        jsr     UpdateRaceTimer

        lda     FrameCounter
        anda    #$07
        bne     RunRaceStatusTimer
        jsr     UpdateRaceHud

RunRaceStatusTimer:
        tst     RaceStatusTimer
        beq     RunRaceCheckFinished
        tst     RaceWarningActive
        beq     RunRaceStatusTimerTick
        lda     FrameCounter
        anda    #$07
        bne     RunRaceStatusTimerTick
        ldu     #StatusWrongDirectionText
        jsr     DrawRaceWarning
RunRaceStatusTimerTick:
        dec     RaceStatusTimer
        bne     RunRaceCheckFinished
        jsr     DrawRaceTrackNameStatus

RunRaceCheckFinished:
        tst     AttractMode
        beq     RunRaceCheckNormalFinished
        jsr     CheckAttractRaceEnd
        lbcc    RunGameFrameDone
        lbra    ReturnToTitle

RunRaceCheckNormalFinished:
        lda     RacePhase
        cmpa    #RACE_PHASE_FINISHED
        lbne    RunGameFrameDone

RunRaceFinished:
        tst     AttractMode
        lbne    ReturnToTitle
        lda     #GAME_STATE_RESULTS
        sta     GameState
        jsr     UpdateRaceHud
        jsr     DrawResultsStatus
        jsr     SoundFinish
        lbra    RunGameFrameDone

; Count only active racing frames. Reaching zero uses the same finished phase
; and results flow as completing the fourth lap.
UpdateRaceTimer:
        lda     RacePhase
        cmpa    #RACE_PHASE_ACTIVE
        bne     UpdateRaceTimerDone
        ; Once the player has crossed the final gate, let the visual coast
        ; complete instead of allowing the clock to cut it short.
        tst     CarFinishTimer
        bne     UpdateRaceTimerDone
        dec     RaceTimeFrames
        bne     UpdateRaceTimerDone
        lda     #GAME_FRAMES_PER_SECOND
        sta     RaceTimeFrames
        dec     RaceTimeSeconds
        bne     UpdateRaceTimerDone
        lda     #RACE_PHASE_FINISHED
        sta     RacePhase
UpdateRaceTimerDone:
        rts

RunCountdownFrame:
        dec     RaceCountdown
        lda     RaceCountdown
        cmpa    #GAME_FRAMES_PER_SECOND*2
        beq     RunCountdownRedOff
        cmpa    #GAME_FRAMES_PER_SECOND
        beq     RunCountdownYellowOff
        tsta
        lbne    RunGameFrameDone

        lda     #RACE_PHASE_ACTIVE
        sta     RacePhase
        jsr     EraseRaceStartSignal
        lda     #25
        sta     RaceStatusTimer
        ldu     #StatusGoText
        jsr     DrawRaceStatus
        jsr     SoundRaceStart
        lbra    RunGameFrameDone

RunCountdownRedOff:
        lda     #START_SIGNAL_YELLOW_MASK+START_SIGNAL_GREEN_MASK
        sta     RaceStartSignalState
        lda     #COLOR_START_LIGHT_OFF
        sta     DrawCellColor
        lda     #START_SIGNAL_RED_COLUMN
        jsr     UpdateRaceStartLightColor
        ldu     #StatusTwoText
        bra     RunCountdownBeep
RunCountdownYellowOff:
        lda     #START_SIGNAL_GREEN_MASK
        sta     RaceStartSignalState
        lda     #COLOR_START_LIGHT_OFF
        sta     DrawCellColor
        lda     #START_SIGNAL_YELLOW_COLUMN
        jsr     UpdateRaceStartLightColor
        ldu     #StatusOneText
RunCountdownBeep:
        jsr     DrawRaceStatus
        jsr     SoundCountdown
        lbra    RunGameFrameDone

RunResultsFrame:
        lda     Action_Press
        bita    #ACTION_THROTTLE_MASK
        lbeq    RunGameFrameDone
        jsr     AdvanceCircuit
        jsr     StartNewRace
        lbra    RunGameFrameDone

; Carry is set when any car has won or the 20-second demo budget expires.
CheckAttractRaceEnd:
        ldx     #CarFinished
        ldb     #CAR_COUNT
CheckAttractWinnerNext:
        tst     ,x+
        bne     CheckAttractRaceEnded
        decb
        bne     CheckAttractWinnerNext

        ldd     AttractPlayFrames
        beq     CheckAttractRaceEnded
        subd    #1
        std     AttractPlayFrames
        beq     CheckAttractRaceEnded
        andcc   #$FE
        rts
CheckAttractRaceEnded:
        orcc    #$01
        rts

ReturnToTitle:
        clr     AttractMode
        clr     TitleIdleFrames
        clr     TitleIdleFrames+1
        clr     AttractPlayFrames
        clr     AttractPlayFrames+1
        clr     CarsDrawn
        lda     #GAME_STATE_TITLE
        sta     GameState
        jmp     DrawTitleScreen

; Eight-bit maximal-length LFSR. It advances in every game state, so repeated
; demos do not cycle through circuits in a fixed title-only sequence.
AdvanceAttractRandom:
        lda     AttractRandom
        lsra
        bcc     AdvanceAttractRandomStore
        eora    #$B8
AdvanceAttractRandomStore:
        sta     AttractRandom
        rts

AdvanceCircuit:
        inc     TrackIndex
        lda     TrackIndex
        cmpa    #CIRCUIT_COUNT
        blo     AdvanceCircuitDone
        clr     TrackIndex
AdvanceCircuitDone:
        rts

RunGameFrameDone:
        rts
