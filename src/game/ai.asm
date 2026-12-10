;==============================================================================
; Lightweight ordered-waypoint drone drivers
;==============================================================================

InitDroneAI:
        ldx     #CarWaypoint
        ldb     #CAR_COUNT
        clra
InitDroneAIClear:
        sta     ,x+
        decb
        bne     InitDroneAIClear
        ifndef  CLASSIC_TRACKS
        sta     WideDronePaceTick
        ldx     #WideDroneSteerPhase
        ldb     #CAR_COUNT
InitDroneSteerPhaseClear:
        sta     ,x+
        decb
        bne     InitDroneSteerPhaseClear
        endc
        rts

UpdateDroneAI:
        lda     RacePhase
        cmpa    #RACE_PHASE_ACTIVE
        bne     UpdateDroneAIDone
        lda     HumanCount
        sta     CurrentCar
UpdateDroneAINext:
        ; A preceding car can become the third finisher in this same update.
        lda     RacePhase
        cmpa    #RACE_PHASE_ACTIVE
        bne     UpdateDroneAIDone
        ifndef  CLASSIC_TRACKS
        jsr     UpdateCurrentDroneAI
        bra     UpdateDroneAIAdvance
UpdateCurrentDroneAI:
        endc
        ; The player shares the waypoint driver only during attract mode.
        ; No car advances its waypoint while recovery carries it.
        ldb     CurrentCar
        ldx     #CarCrashState
        tst     b,x
        bne     UpdateDroneAISkip
        ldx     #CarAirTimer
        tst     b,x
        bne     UpdateDroneAISkip
        ldx     #CarFinished
        tst     b,x
        bne     UpdateDroneAISkip
        ldx     #CarFinishTimer
        tst     b,x
        bne     UpdateDroneAISkip
        jsr     CheckDroneWaypoint
        ldb     CurrentCar
        ldx     #CarFinishTimer
        tst     b,x
        bne     UpdateDroneAISkip

        ; A car which has not reached another waypoint for a full byte of
        ; frames is no longer racing reliably. Return it to the last verified
        ; centreline waypoint without invoking helicopter recovery: that
        ; remains reserved for confirmed high-speed track impacts.
        ldb     CurrentCar
        ldx     #CarStuckTimer
        inc     b,x
        bne     UpdateDroneAISteer
        clr     b,x
        jsr     RecoverCurrentDroneFromStall
UpdateDroneAISteer:
        jsr     SteerCurrentDrone
UpdateDroneAISkip:
        ifndef  CLASSIC_TRACKS
        rts
UpdateDroneAIAdvance:
        endc
        inc     CurrentCar
        lda     CurrentCar
        cmpa    #CAR_COUNT
        blo     UpdateDroneAINext
UpdateDroneAIDone:
        rts

        ifndef  CLASSIC_TRACKS
; Spread the extra steps over alternate race updates, at most one per update.
; Each 20-update cycle gives cyan five, green three, and red two extra steps.
UpdateWideDronePace:
        lda     RacePhase
        cmpa    #RACE_PHASE_ACTIVE
        bne     UpdateWideDronePaceDone
        tst     AttractMode
        bne     UpdateWideDronePaceDone
        ldb     WideDronePaceTick
        inc     WideDronePaceTick
        cmpb    #(WideDronePaceCarsEnd-WideDronePaceCars)*2-1
        bne     UpdateWideDronePaceSelect
        clr     WideDronePaceTick
UpdateWideDronePaceSelect:
        lsrb
        bcc     UpdateWideDronePaceDone
        ldx     #WideDronePaceCars
        ldb     b,x
        cmpb    HumanCount
        blo     UpdateWideDronePaceDone
        ldx     #CarFinished
        tst     b,x
        bne     UpdateWideDronePaceDone
        ldx     #CarFinishTimer
        tst     b,x
        bne     UpdateWideDronePaceDone
        ldx     #CarCrashState
        tst     b,x
        bne     UpdateWideDronePaceDone

        ; Give this car the opposite steering phase for its extra step.
        ldx     #WideDroneSteerPhase
        inc     b,x
        stb     CurrentCar
        jsr     UpdateCurrentDroneAI
        jsr     MoveCurrentCar
        jmp     TickCurrentCarFinishCoast
UpdateWideDronePaceDone:
        rts

WideDronePaceCars:
        fcb     2,3,2,1,2,3,2,1,2,3
WideDronePaceCarsEnd:
        endc

RecoverCurrentDroneFromStall:
        ldb     CurrentCar
        lslb
        ldx     #CarSafeXFixed
        leax    b,x
        ldu     #CarXFixed
        leau    b,u
        ldd     ,x
        std     ,u

        ldb     CurrentCar
        lslb
        ldx     #CarSafeYFixed
        leax    b,x
        ldu     #CarYFixed
        leau    b,u
        ldd     ,x
        std     ,u

        ldb     CurrentCar
        ldx     #CarSafeLayer
        lda     b,x
        ldx     #CarLayer
        sta     b,x
        ldx     #CarSpeed
        clr     b,x
        ldx     #CarCollisionGrace
        clr     b,x
        ldx     #CarTrackEscape
        clr     b,x

        jsr     ComputeDroneDesiredHeading
        ldb     CurrentCar
        ldx     #CarHeading
        lda     DesiredHeading
        sta     b,x
        rts

CheckDroneWaypoint:
        jsr     GetCurrentCarPixel
        ldb     CurrentCar
        ldx     #CarWaypoint
        lda     b,x
        sta     PhysicsDelta

        ; Target X proximity.
        ldb     PhysicsDelta
        lslb
        ldx     SelectedAiWaypointXPointer
        ldd     b,x
        subd    PhysicsPixelX
        bpl     CheckDroneWaypointXPositive
        coma
        comb
        addd    #1
CheckDroneWaypointXPositive:
        cmpd    #AI_WAYPOINT_RADIUS
        bhs     CheckDroneWaypointDone

        ; Target Y proximity.
        ldb     PhysicsDelta
        ldx     SelectedAiWaypointYPointer
        lda     b,x
        suba    PhysicsPixelY
        bpl     CheckDroneWaypointYPositive
        nega
CheckDroneWaypointYPositive:
        cmpa    #AI_WAYPOINT_RADIUS
        bhs     CheckDroneWaypointDone
        jsr     AdvanceDroneWaypoint
CheckDroneWaypointDone:
        rts

AdvanceDroneWaypoint:
        jsr     StoreCurrentDroneSafeWaypoint
        ldb     CurrentCar
        ldx     #CarWaypoint
        lda     b,x
        inca
        ldb     TrackIndex
        cmpb    #CIRCUIT_TWIN_LOBES_INDEX
        bne     AdvanceDroneWaypointStandardMask
        anda    #AI_DENSE_WAYPOINT_COUNT-1
        bra     AdvanceDroneWaypointStore
AdvanceDroneWaypointStandardMask:
        anda    #AI_WAYPOINT_COUNT-1
AdvanceDroneWaypointStore:
        sta     PhysicsDelta
        ldb     CurrentCar
        ldx     #CarWaypoint
        sta     b,x
        lda     PhysicsDelta
        lsra
        ldb     TrackIndex
        cmpb    #CIRCUIT_TWIN_LOBES_INDEX
        bne     AdvanceDroneWaypointCheckpointReady
        ; Keep the dense 32-point circuit comparable with the standard
        ; 16-point circuits in the live position ranking.
        lsra
AdvanceDroneWaypointCheckpointReady:
        ldb     CurrentCar
        ldx     #CarCheckpoint
        sta     b,x
        tst     PhysicsDelta
        bne     AdvanceDroneWaypointDone

        ldx     #CarLap
        inc     b,x
        lda     b,x
        cmpa    #RACE_LAPS
        blo     AdvanceDroneWaypointDone
        lda     #RACE_LAPS
        sta     b,x
        ldx     #CarFinishTimer
        lda     #CAR_FINISH_COAST_FRAMES
        sta     b,x
        jsr     RecordCurrentCarFinish
AdvanceDroneWaypointDone:
        rts

; Waypoint coordinates are authored on the racing-line centre. Store the
; reached target rather than a possibly displaced car position so helicopter
; recovery always returns to a known-drivable location.
StoreCurrentDroneSafeWaypoint:
        ldb     CurrentCar
        ldx     #CarWaypoint
        lda     b,x
        sta     PhysicsDelta

        ldb     PhysicsDelta
        lslb
        ldx     SelectedAiWaypointXPointer
        ldd     b,x
        lslb
        rola
        lslb
        rola
        lslb
        rola
        pshs    d
        ldb     CurrentCar
        lslb
        ldx     #CarSafeXFixed
        leax    b,x
        puls    d
        std     ,x

        ldb     PhysicsDelta
        ldx     SelectedAiWaypointYPointer
        lda     b,x
        tfr     a,b
        clra
        lslb
        rola
        lslb
        rola
        lslb
        rola
        pshs    d
        ldb     CurrentCar
        lslb
        ldx     #CarSafeYFixed
        leax    b,x
        puls    d
        std     ,x

        ldb     CurrentCar
        ldx     #CarHeading
        lda     b,x
        ldx     #CarSafeHeading
        sta     b,x
        ldx     #CarLayer
        lda     b,x
        ldx     #CarSafeLayer
        sta     b,x
        ldx     #CarStuckTimer
        clr     b,x
        rts

SteerCurrentDrone:
        ; Shared collision physics has already selected an escape heading.
        ; Preserve it for the same grace window used by the player so waypoint
        ; steering cannot immediately turn a drone back into the car or curb
        ; it is trying to leave. Throttle control continues below, allowing
        ; the drone to resume moving instead of waiting out the grace period.
        ldb     CurrentCar
        ldx     #CarCollisionGrace
        tst     b,x
        bne     SteerCurrentDroneSpeed
        ldx     #CarTrackEscape
        tst     b,x
        bne     SteerCurrentDroneSpeed
        ifdef   CLASSIC_TRACKS
        jsr     ComputeDroneDesiredHeading
        endc

        ; Each drone turns on a different phase, reducing bunching.
        lda     FrameCounter
        adda    CurrentCar
        ifndef  CLASSIC_TRACKS
        ldb     CurrentCar
        ldx     #WideDroneSteerPhase
        eora    b,x
        endc
        bita    #$01
        bne     SteerCurrentDroneSpeed
        ifndef  CLASSIC_TRACKS
        jsr     ComputeDroneDesiredHeading
        endc
        ldb     CurrentCar
        ldx     #CarHeading
        lda     b,x
        sta     PhysicsDelta
        lda     DesiredHeading
        suba    PhysicsDelta
        anda    #$0F
        beq     SteerCurrentDroneSpeed
        cmpa    #8
        bhs     SteerCurrentDroneLeft
        inc     b,x
        lda     b,x
        anda    #$0F
        sta     b,x
        bra     SteerCurrentDroneSpeed
SteerCurrentDroneLeft:
        dec     b,x
        lda     b,x
        anda    #$0F
        sta     b,x

SteerCurrentDroneSpeed:
        ldb     CurrentCar
        ldx     #CarWaypoint
        lda     b,x
        tfr     a,b
        ldx     SelectedAiWaypointSpeedPointer
        lda     b,x
        sta     PhysicsDelta
        ; Stagger the pace so the three drones form a visible field instead
        ; of converging on the same point at the same instant.
        suba    CurrentCar
        ; AI car 1 retains its 230/256 waypoint scale. On authored peak-speed
        ; straights, cars 1 and 2 reach bands 6 and 7 respectively. Restricting
        ; the boost to those straights preserves the lower corner targets.
        ldb     CurrentCar
        cmpb    #1
        bne     SteerCurrentDroneApplyPeakPace
        ldb     #AI_ONE_SPEED_SCALE_256
        mul
SteerCurrentDroneApplyPeakPace:
        ldb     PhysicsDelta
        cmpb    #AI_PEAK_WAYPOINT_SPEED
        bne     SteerCurrentDroneApplyFastSectionPace
        ldb     CurrentCar
        cmpb    #1
        bne     SteerCurrentDroneApplyTwoPeakPace
        adda    #AI_ONE_PEAK_SPEED_BONUS
        bra     SteerCurrentDroneApplyFastSectionPace
SteerCurrentDroneApplyTwoPeakPace:
        cmpb    #2
        bne     SteerCurrentDroneApplyFastSectionPace
        adda    #AI_TWO_PEAK_SPEED_BONUS
SteerCurrentDroneApplyFastSectionPace:
        ; Give every racing drone one additional movement band on authored
        ; fast sections. Corner targets remain untouched. AI car 2 already has
        ; band 7 at the peak target, so keep that ramp-safe value unchanged.
        ldb     CurrentCar
        beq     SteerCurrentDroneStoreSpeed
        cmpb    #2
        bne     SteerCurrentDroneLoadFastSectionBase
        ldb     PhysicsDelta
        cmpb    #AI_PEAK_WAYPOINT_SPEED
        beq     SteerCurrentDroneStoreSpeed
SteerCurrentDroneLoadFastSectionBase:
        ldb     PhysicsDelta
        cmpb    #AI_FAST_WAYPOINT_MIN_SPEED
        bhs     SteerCurrentDroneAddFastSectionPace
        ldb     TrackIndex
        cmpb    #CIRCUIT_TWIN_LOBES_INDEX
        bne     SteerCurrentDroneStoreSpeed
        ldb     PhysicsDelta
        cmpb    #AI_DENSE_FAST_WAYPOINT_MIN_SPEED
        blo     SteerCurrentDroneStoreSpeed
SteerCurrentDroneAddFastSectionPace:
        adda    #AI_FAST_SECTION_SPEED_BONUS
        cmpa    #CAR_MAX_SPEED
        bls     SteerCurrentDroneStoreSpeed
        lda     #CAR_MAX_SPEED
SteerCurrentDroneStoreSpeed:
        sta     PhysicsDelta
        ldb     CurrentCar
        ldx     #CarSpeed
        lda     b,x
        cmpa    PhysicsDelta
        beq     SteerCurrentDroneDone
        bhi     SteerCurrentDroneSlow
        inc     b,x
        rts
SteerCurrentDroneSlow:
        dec     b,x
SteerCurrentDroneDone:
        rts

; Recompute a 16-way target vector every frame. Four slope bands on each side
; select the intermediate silhouettes as well as the cardinals and diagonals,
; keeping the drones centred through the arcade layouts' narrow connectors.
ComputeDroneDesiredHeading:
        jsr     GetCurrentCarPixel
        ldb     CurrentCar
        ldx     #CarWaypoint
        lda     b,x
        sta     PhysicsDelta

        ; Signed 16-bit X distance, saturated to one byte for comparisons.
        clr     AiDirectionX
        ldb     PhysicsDelta
        lslb
        ldx     SelectedAiWaypointXPointer
        ldd     b,x
        subd    PhysicsPixelX
        beq     ComputeDroneXZero
        bpl     ComputeDroneXPositive
        dec     AiDirectionX
        coma
        comb
        addd    #1
        bra     ComputeDroneStoreAbsX
ComputeDroneXPositive:
        inc     AiDirectionX
ComputeDroneStoreAbsX:
        tsta
        beq     ComputeDroneStoreAbsXLow
        ldb     #$FF
ComputeDroneStoreAbsXLow:
        stb     AiAbsX
        bra     ComputeDroneDistanceY
ComputeDroneXZero:
        clr     AiAbsX

ComputeDroneDistanceY:
        ; Promote Y to 16 bits before subtraction because the playfield is
        ; taller than an eight-bit signed range.
        clr     AiDirectionY
        ldb     PhysicsDelta
        ldx     SelectedAiWaypointYPointer
        lda     b,x
        tfr     a,b
        clra
        subb    PhysicsPixelY
        sbca    #0
        tsta
        bne     ComputeDroneYSign
        tstb
        beq     ComputeDroneYZero
ComputeDroneYSign:
        tsta
        bpl     ComputeDroneYPositive
        dec     AiDirectionY
        coma
        comb
        addd    #1
        bra     ComputeDroneStoreAbsY
ComputeDroneYPositive:
        inc     AiDirectionY
ComputeDroneStoreAbsY:
        tsta
        beq     ComputeDroneStoreAbsYLow
        ldb     #$FF
ComputeDroneStoreAbsYLow:
        stb     AiAbsY
        bra     ComputeDroneChooseAxis
ComputeDroneYZero:
        clr     AiAbsY

ComputeDroneChooseAxis:
        tst     AiDirectionX
        lbeq    ComputeDroneVertical
        tst     AiDirectionY
        lbeq    ComputeDroneHorizontal

        ; Split a quadrant into horizontal, shallow, diagonal, steep, and
        ; vertical bands. This also exercises every authored car direction.
        lda     AiAbsX
        lsra
        lsra
        cmpa    AiAbsY
        bhs     ComputeDroneHorizontal
        lda     AiAbsX
        lsra
        cmpa    AiAbsY
        bhs     ComputeDroneShallowHorizontal
        lda     AiAbsY
        lsra
        lsra
        cmpa    AiAbsX
        bhs     ComputeDroneVertical
        lda     AiAbsY
        lsra
        cmpa    AiAbsX
        bhs     ComputeDroneSteepVertical

        tst     AiDirectionX
        bmi     ComputeDroneDiagonalLeft
        tst     AiDirectionY
        bmi     ComputeDroneNorthEast
        lda     #2
        bra     ComputeDroneStoreHeading
ComputeDroneNorthEast:
        lda     #14
        bra     ComputeDroneStoreHeading
ComputeDroneDiagonalLeft:
        tst     AiDirectionY
        bmi     ComputeDroneNorthWest
        lda     #6
        bra     ComputeDroneStoreHeading
ComputeDroneNorthWest:
        lda     #10
        bra     ComputeDroneStoreHeading

ComputeDroneShallowHorizontal:
        tst     AiDirectionX
        bmi     ComputeDroneShallowLeft
        tst     AiDirectionY
        bmi     ComputeDroneShallowNorthEast
        lda     #1
        bra     ComputeDroneStoreHeading
ComputeDroneShallowNorthEast:
        lda     #15
        bra     ComputeDroneStoreHeading
ComputeDroneShallowLeft:
        tst     AiDirectionY
        bmi     ComputeDroneShallowNorthWest
        lda     #7
        bra     ComputeDroneStoreHeading
ComputeDroneShallowNorthWest:
        lda     #9
        bra     ComputeDroneStoreHeading

ComputeDroneSteepVertical:
        tst     AiDirectionX
        bmi     ComputeDroneSteepLeft
        tst     AiDirectionY
        bmi     ComputeDroneSteepNorthEast
        lda     #3
        bra     ComputeDroneStoreHeading
ComputeDroneSteepNorthEast:
        lda     #13
        bra     ComputeDroneStoreHeading
ComputeDroneSteepLeft:
        tst     AiDirectionY
        bmi     ComputeDroneSteepNorthWest
        lda     #5
        bra     ComputeDroneStoreHeading
ComputeDroneSteepNorthWest:
        lda     #11
        bra     ComputeDroneStoreHeading

ComputeDroneHorizontal:
        tst     AiDirectionX
        bmi     ComputeDroneWest
        clra
        bra     ComputeDroneStoreHeading
ComputeDroneWest:
        lda     #8
        bra     ComputeDroneStoreHeading

ComputeDroneVertical:
        tst     AiDirectionY
        bmi     ComputeDroneNorth
        lda     #4
        bra     ComputeDroneStoreHeading
ComputeDroneNorth:
        lda     #12
ComputeDroneStoreHeading:
        sta     DesiredHeading
        rts
