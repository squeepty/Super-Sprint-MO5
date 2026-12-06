;==============================================================================
; Title, countdown, race, and result flow
;==============================================================================

InitGame:
        clr     ControlMode
        clr     FrameCounter
        clr     GameState
        clr     TrackIndex
        clr     AttractMode
        clr     TitleIdleFrames
        clr     TitleIdleFrames+1
        clr     AttractPlayFrames
        clr     AttractPlayFrames+1
        ldx     #CircuitLapRecords
        lda     #CIRCUIT_COUNT*2
InitGameClearLapRecords:
        clr     ,x+
        deca
        bne     InitGameClearLapRecords
        lda     #$A5
        sta     AttractRandom
        jmp     DrawTitleScreen

RunGameFrame:
        inc     FrameCounter
        jsr     AdvanceAttractRandom
        jsr     ReadInput
        ; Advance at most one tightly bounded sound burst before any track
        ; restoration exposes the next frame.
        jsr     UpdateSound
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
        lda     Dpad_Press
        bita    #DPAD_LEFT_MASK
        beq     RunTitleCheckRight
        dec     ControlMode
        bra     RunTitleModeChanged
RunTitleCheckRight:
        bita    #DPAD_RIGHT_MASK
        beq     RunTitleConfirm
        inc     ControlMode
RunTitleModeChanged:
        lda     ControlMode
        anda    #3
        sta     ControlMode
        jmp     DrawControlMode
RunTitleConfirm:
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
        lda     Action_Press
        bita    #ACTION_TRACK_SELECT_MASK
        lbne    ReturnToTitle
        lda     Dpad_Press
        ora     PlayerTwoPress
        bita    #DPAD_LEFT_MASK
        bne     RunTrackSelectPreviousCircuit
        bita    #DPAD_UP_MASK
        bne     RunTrackSelectPreviousCircuit
        bita    #DPAD_RIGHT_MASK
        bne     RunTrackSelectNextCircuit
        bita    #DPAD_DOWN_MASK
        bne     RunTrackSelectNextCircuit

        lda     Action_Press
        ora     PlayerTwoPress+1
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
        clra
        tst     AttractMode
        bne     StartRaceDriversReady
        inca
        tst     ControlMode
        beq     StartRaceDriversReady
        inca
StartRaceDriversReady:
        sta     HumanCount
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
        ; T returns a normal race directly to track selection. Test its press
        ; edge before phase logic so it also works during countdown and finish.
        ; During attract mode it follows the any-input return-to-title rule.
        lda     Action_Press
        bita    #ACTION_TRACK_SELECT_MASK
        beq     RunRaceCheckAttractInput
        tst     AttractMode
        lbne    ReturnToTitle
        lbra    ReturnToTrackSelection

        ; A control press immediately returns an unattended demo to the title.
RunRaceCheckAttractInput:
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
        jsr     UpdatePlayerLapTimer
        jsr     UpdatePlayerControls
        jsr     UpdateDroneAI
        jsr     UpdateRacePhysics
        jsr     EraseCars
        jsr     UpdateSurfaceFeedback
        jsr     DrawCars
        jsr     UpdateRaceTimer

        lda     FrameCounter
        anda    #$07
        bne     RunRaceStatusTimer
        jsr     UpdateRaceHud

RunRaceStatusTimer:
        jsr     UpdateRaceStatusLine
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

; Each warning lasts its own interval. Redraw when either driver enters or
; leaves the warning display, or when the flashing colour changes.
UpdateRaceStatusLine:
        clrb
        tst     PlayerWarningTimer
        beq     CheckSecondWarning
        dec     PlayerWarningTimer
        incb
CheckSecondWarning:
        tst     PlayerWarningTimer+1
        beq     CheckWarningDisplay
        dec     PlayerWarningTimer+1
        orb     #2
CheckWarningDisplay:
        cmpb    WarningDrivers
        beq     CheckStatusFlash
        stb     WarningDrivers
        beq     RestoreTrackName
        bra     ShowDriverWarning
CheckStatusFlash:
        tstb
        beq     TickRaceStatus
        lda     FrameCounter
        anda    #7
        bne     UpdateRaceStatusDone
ShowDriverWarning:
        clr     RaceStatusTimer
        jmp     DrawRaceWarning
TickRaceStatus:
        tst     RaceStatusTimer
        beq     UpdateRaceStatusDone
        dec     RaceStatusTimer
        beq     RestoreTrackName
UpdateRaceStatusDone:
        rts
RestoreTrackName:
        jmp     DrawRaceTrackNameStatus

; Time only the human player's live lap. Crossing the final gate freezes its
; value before the normal race transitions immediately to results.
UpdatePlayerLapTimer:
        tst     AttractMode
        bne     UpdatePlayerLapTimerDone
        ldb     HumanCount
        ldx     #CarLap
        ldu     #PlayerLapTime
UpdateHumanLapClock:
        lda     ,x+
        cmpa    #RACE_LAPS
        bhs     UpdateHumanLapClockNext
        pshs    b
        ldd     ,u
        addd    #1
        std     ,u
        puls    b
UpdateHumanLapClockNext:
        leau    2,u
        decb
        bne     UpdateHumanLapClock
UpdatePlayerLapTimerDone:
        rts

; Count only active racing updates. Their measured 25 Hz cadence makes each
; group of RACE_UPDATES_PER_SECOND updates one wall-clock second.
UpdateRaceTimer:
        lda     RacePhase
        cmpa    #RACE_PHASE_ACTIVE
        bne     UpdateRaceTimerDone
        dec     RaceTimeFrames
        bne     UpdateRaceTimerDone
        lda     #RACE_UPDATES_PER_SECOND
        sta     RaceTimeFrames
        dec     RaceTimeSeconds
        jsr     UpdateRaceHudTime
        tst     RaceTimeSeconds
        bne     UpdateRaceTimerDone
        lda     #RACE_PHASE_FINISHED
        sta     RacePhase
UpdateRaceTimerDone:
        rts

RunCountdownFrame:
        dec     RaceCountdown
        lda     RaceCountdown
        cmpa    #VIDEO_FRAMES_PER_SECOND*2
        beq     RunCountdownRedOff
        cmpa    #VIDEO_FRAMES_PER_SECOND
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
        jmp     ReturnToTrackSelection

; Carry is set when the attract three-finisher rule ends the heat or the
; 20-second demo budget expires.
CheckAttractRaceEnd:
        lda     RacePhase
        cmpa    #RACE_PHASE_ACTIVE
        bne     CheckAttractRaceEnded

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

ReturnToTrackSelection:
        clr     AttractMode
        clr     AttractPlayFrames
        clr     AttractPlayFrames+1
        clr     CarsDrawn
        lda     #GAME_STATE_TRACK_SELECT
        sta     GameState
        jmp     DrawTrackSelectionScreen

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
