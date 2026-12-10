;==============================================================================
; Fixed-point car physics, collision, and lap rules
;==============================================================================

InitRacePhysics:
        clr     CarsDrawn
        ldx     #HelicopterDrawn
        ldb     #CAR_COUNT
        clra
InitRaceClearHelicopterDrawn:
        sta     ,x+
        decb
        bne     InitRaceClearHelicopterDrawn
        clr     PlayerGateIndex
        clr     PlayerGateIndex+1
        lda     #PLAYER_GATE_COUNT-1
        sta     PlayerGateZone
        sta     PlayerGateZone+1
        clr     PlayerGateProbe
        clr     PlayerWrongDirectionCount
        clr     PlayerWrongDirectionCount+1
        lda     #PLAYER_GATE_NO_ZONE
        sta     PlayerWrongDirectionGate
        sta     PlayerWrongDirectionGate+1
        clr     WarningDrivers
        clr     PlayerWarningTimer
        clr     PlayerWarningTimer+1
        clr     RaceStartSignalState
        clr     RaceStartSignalVisible
        clr     RacePosition
        clr     RacePosition+1
        inc     RacePosition
        inc     RacePosition+1
        clr     RaceFinishCount
        clr     PlayerLapTime
        clr     PlayerLapTime+1
        clr     PlayerLapTime+2
        clr     PlayerLapTime+3
        clr     RaceBestLapTime
        clr     RaceBestLapTime+1
        clr     RaceBestLapTime+2
        clr     RaceBestLapTime+3
        clr     RacePhase
        lda     #RACE_COUNTDOWN_FRAMES
        sta     RaceCountdown
        lda     #RACE_TIME_SECONDS
        sta     RaceTimeSeconds
        lda     #RACE_UPDATES_PER_SECOND
        sta     RaceTimeFrames

        clr     SurfaceFeedbackNext
        ldx     #SurfaceFeedbackTimer
        ldb     #SURFACE_FEEDBACK_COUNT
        clra
InitRaceClearSurfaceFeedback:
        sta     ,x+
        decb
        bne     InitRaceClearSurfaceFeedback

        ldb     TrackIndex
        lslb
        ldx     #CircuitCarStartXPointers
        ldu     b,x
        ldx     #CarXFixed
        ldy     #CAR_COUNT
InitRaceCopyX:
        ldd     ,u++
        std     ,x++
        leay    -1,y
        bne     InitRaceCopyX

        ldb     TrackIndex
        lslb
        ldx     #CircuitCarStartYPointers
        ldu     b,x
        ldx     #CarYFixed
        ldy     #CAR_COUNT
InitRaceCopyY:
        ldd     ,u++
        std     ,x++
        leay    -1,y
        bne     InitRaceCopyY

        ldx     #CarSpeed
        ldb     #CAR_COUNT*10
        clra
InitRaceClearArrays:
        sta     ,x+
        decb
        bne     InitRaceClearArrays

        ldx     #CarHeading
        ldu     #CarStartHeading
        ldb     #CAR_COUNT
InitRaceCopyHeading:
        lda     ,u+
        sta     ,x+
        decb
        bne     InitRaceCopyHeading

        ; Seed a known-drivable recovery point for every car. The player's
        ; entry is later advanced by directional gates; drones refresh theirs
        ; whenever they reach a racing-line waypoint.
        ldx     #CarXFixed
        ldu     #CarSafeXFixed
        ldy     #CAR_COUNT
InitRaceCopySafeX:
        ldd     ,x++
        std     ,u++
        leay    -1,y
        bne     InitRaceCopySafeX

        ldx     #CarYFixed
        ldu     #CarSafeYFixed
        ldy     #CAR_COUNT
InitRaceCopySafeY:
        ldd     ,x++
        std     ,u++
        leay    -1,y
        bne     InitRaceCopySafeY

        ldx     #CarHeading
        ldu     #CarSafeHeading
        ldb     #CAR_COUNT
InitRaceCopySafeHeading:
        lda     ,x+
        sta     ,u+
        decb
        bne     InitRaceCopySafeHeading

        ldx     #CarSafeLayer
        ldb     #CAR_COUNT*12
        clra
InitRaceClearRecoveryState:
        sta     ,x+
        decb
        bne     InitRaceClearRecoveryState
        rts

; Digital steering retains the original cabinet rhythm: throttle builds speed,
; releasing it coasts, Down brakes hard, and the wheel remains responsive.
UpdatePlayerControls:
        tst     HumanCount
        beq     UpdateDriversDone
        ldy     #0
        ldx     #Input_Held
        jsr     DriveHumanCar
        lda     HumanCount
        cmpa    #2
        blo     UpdateDriversDone
        ldy     #1
        ldx     #PlayerTwoHeld
        bra     DriveHumanCar
UpdateDriversDone:
        rts
; Y selects the car, X points at its direction/action pair.
DriveHumanCar:
        tst     CarFinished,y
        lbne    UpdatePlayerControlsDone
        tst     CarFinishTimer,y
        lbne    UpdatePlayerControlsDone
        tst     PlayerCrashState,y
        lbne    UpdatePlayerControlsDone
        tst     CarAirTimer,y
        lbne    UpdatePlayerControlsDone

        lda     ,x
        bita    #DPAD_DOWN_MASK
        beq     UpdatePlayerThrottle
        lda     CarSpeed,y
        suba    #3
        bcc     UpdatePlayerStoreBrake
        clra
UpdatePlayerStoreBrake:
        sta     CarSpeed,y
        bra     UpdatePlayerSteering

UpdatePlayerThrottle:
        lda     1,x
        bita    #ACTION_THROTTLE_MASK
        beq     UpdatePlayerCoast
        lda     CarSpeed,y
        cmpa    #CAR_MAX_SPEED
        bhs     UpdatePlayerSteering
        inca
        sta     CarSpeed,y
        bra     UpdatePlayerSteering

UpdatePlayerCoast:
        lda     FrameCounter
        anda    #$03
        bne     UpdatePlayerSteering
        tst     CarSpeed,y
        beq     UpdatePlayerSteering
        dec     CarSpeed,y

UpdatePlayerSteering:
        lda     FrameCounter
        bita    #$01
        bne     UpdatePlayerControlsDone
        lda     CarSpeed,y
        cmpa    #4
        blo     UpdatePlayerControlsDone
        lda     ,x
        bita    #DPAD_LEFT_MASK
        beq     UpdatePlayerSteerRight
        dec     CarHeading,y
        lda     CarHeading,y
        anda    #$0F
        sta     CarHeading,y
UpdatePlayerSteerRight:
        lda     ,x
        bita    #DPAD_RIGHT_MASK
        beq     UpdatePlayerControlsDone
        inc     CarHeading,y
        lda     CarHeading,y
        anda    #$0F
        sta     CarHeading,y
UpdatePlayerControlsDone:
        rts

UpdateRacePhysics:
        clr     CurrentCar
UpdateRacePhysicsNext:
        ldb     CurrentCar
        ldx     #CarFinished
        tst     b,x
        bne     UpdateRacePhysicsSkip
        jsr     MoveCurrentCar
        jsr     TickCurrentCarFinishCoast
UpdateRacePhysicsSkip:
        inc     CurrentCar
        lda     CurrentCar
        cmpa    #CAR_COUNT
        blo     UpdateRacePhysicsNext
        ifndef  CLASSIC_TRACKS
        jsr     UpdateWideDronePace
        endc
        clr     CurrentCar
UpdateHumanProgress:
        ldb     CurrentCar
        cmpb    HumanCount
        bhs     UpdateHumanPositions
        clra
        tfr     d,y
        jsr     UpdatePlayerLap
        inc     CurrentCar
        bra     UpdateHumanProgress
UpdateHumanPositions:
        clr     CurrentCar
UpdateHumanPositionNext:
        ldb     CurrentCar
        clra
        tfr     d,y
        jsr     UpdateRacePosition
        inc     CurrentCar
        lda     CurrentCar
        cmpa    HumanCount
        blo     UpdateHumanPositionNext
        rts

MoveCurrentCar:
        ; Resolve the car's word slots once and keep a rollback copy.
        ldb     CurrentCar
        lslb
        ldx     #CarXFixed
        leax    b,x
        ldd     ,x
        std     OldCarX

        ; LDD replaced B with the low byte of X, so rebuild the array offset
        ; before saving Y. Reusing that byte as an index corrupts OldCarY and
        ; makes the next collision rollback jump the car to an unrelated row.
        ldb     CurrentCar
        lslb
        ldu     #CarYFixed
        leau    b,u
        ldd     ,u
        std     OldCarY

        ; A crashed car is controlled by the flame/helicopter recovery
        ; sequence until it reaches its latest centreline checkpoint.
        ldb     CurrentCar
        ldx     #CarCrashState
        tst     b,x
        beq     MoveCurrentCarTickGrace
        jsr     UpdateCurrentCarCrashRecovery
        rts

MoveCurrentCarTickGrace:
        ldb     CurrentCar
        ldx     #CarCollisionGrace
        tst     b,x
        beq     MoveCurrentCarTickTrackEscape
        dec     b,x
MoveCurrentCarTickTrackEscape:
        ldx     #CarTrackEscape
        tst     b,x
        beq     MoveCurrentCarTickObstacle
        dec     b,x
MoveCurrentCarTickObstacle:
        ldx     #CarObstacleCooldown
        tst     b,x
        beq     MoveCurrentCarFeatures
        dec     b,x

MoveCurrentCarFeatures:
        jsr     UpdateCurrentCarFeatures

MoveCurrentCarApplyVelocity:
        ; Velocity index = (speed band * 16) + heading.
        ldb     CurrentCar
        ldx     #CarSpeed
        lda     b,x
        lsra
        lsra
        lsra
        ldb     #16
        mul
        stb     PhysicsDelta
        ldx     #CarHeading
        ldb     CurrentCar
        lda     b,x
        adda    PhysicsDelta
        sta     PhysicsDelta

        ldx     #CarXFixed
        ldb     CurrentCar
        lslb
        leax    b,x
        ldu     #CarVelocityX
        ldb     PhysicsDelta
        ldb     b,u
        sex
        addd    ,x
        std     ,x

        ldx     #CarYFixed
        ldb     CurrentCar
        lslb
        leax    b,x
        ldu     #CarVelocityY
        ldb     PhysicsDelta
        ldb     b,u
        sex
        addd    ,x
        std     ,x

        ; A finisher coasts as a presentation-only object. Keep its bearing
        ; and velocity, but do not let traffic or a curb pin it on the stripe.
        ldb     CurrentCar
        ldx     #CarFinishTimer
        tst     b,x
        lbne    MoveCurrentCarDone

        ; Detect a completed movement step which overlaps another car. Contact
        ; keeps the new position and bearing, applies the speed penalty, and
        ; opens a shared grace window so the pair can separate.
        jsr     CheckCurrentCarCars
        bcc     MoveCurrentCarCheckTrack
        ldb     CurrentCar
        ldx     #CarSpeed
        lda     b,x
        sta     PhysicsDelta
        lbra    MoveCurrentCarCarImpact

MoveCurrentCarCheckTrack:
        ldb     CurrentCar
        ldx     #CarAirTimer
        tst     b,x
        beq     MoveCurrentCarProbeTrack
        dec     b,x
        lbne    MoveCurrentCarDone
        ; The final airborne step must end on ordinary road. Falling short or
        ; overshooting the landing pad is resolved by the normal impact path.
MoveCurrentCarProbeTrack:
        jsr     CheckCurrentCarTrack
        bcc     MoveCurrentCarTrackClear

        ; A blocked footprint is never committed. Low-speed contact returns to
        ; the last road position, kills momentum, and yaws the car so steering
        ; can find a clear direction without tunnelling through the curb.
MoveCurrentCarAssessTrackImpact:
        ldb     CurrentCar
        ldx     #CarSpeed
        lda     b,x
        sta     PhysicsDelta
        ; A car released by the non-blocking contact window can meet a nearby
        ; curb on the following frames. Resolve that secondary contact as a
        ; soft track impact; car contact must never cascade into helicopter
        ; recovery.
        ldx     #CarCollisionGrace
        tst     b,x
        bne     MoveCurrentCarCapTrackImpact
        ldx     #CarTrackEscape
        tst     b,x
        beq     MoveCurrentCarCheckFastCrash
MoveCurrentCarCapTrackImpact:
        lda     #CAR_CRASH_SPEED-1
MoveCurrentCarCheckFastCrash:
        cmpa    #CAR_CRASH_SPEED
        bhs     MoveCurrentCarFastCrash
MoveCurrentCarSoftWall:
        jsr     RollbackCurrentCarPosition
        ldb     CurrentCar
        ldx     #CarSpeed
        clr     b,x
        jsr     PointCurrentCarAwayFromTrackBorder
        ldb     CurrentCar
        ldx     #CarTrackEscape
        lda     #PLAYER_TRACK_ESCAPE_FRAMES
        sta     b,x
        rts

MoveCurrentCarFastCrash:
        ; The attempted step is already outside the track. Restore the last
        ; complete on-road footprint before starting the flame so a top/left
        ; coordinate underflow cannot relocate one axis to a checkpoint.
        jsr     RollbackCurrentCarPosition
        jsr     StartCurrentCarCrashRecovery
        rts

MoveCurrentCarTrackClear:
        ; Keep a low-speed impact's escape window alive after the rolled-back
        ; footprint tests clear. At speed zero that first clear test occurs
        ; before the car has moved inward at all; clearing here let AI steering
        ; immediately undo the collision-selected heading. The common tick at
        ; the start of MoveCurrentCar expires the window for every car.
        jsr     CheckCurrentCarObstacles
        lbra    MoveCurrentCarDone

; A car-to-car impact keeps the completed movement and bearing while reducing
; velocity. Both participants receive a non-blocking window so AI steering
; cannot deadlock the pair against a curb. It never starts helicopter recovery.
MoveCurrentCarCarImpact:
        ldb     CurrentCar
        ldx     #CarCollisionGrace
        tst     b,x
        bne     MoveCurrentCarDone
        ldx     #CarSpeed
        lda     PhysicsDelta
        lsra
        ; A fast car can still be above the wall-crash threshold after a
        ; simple halving. Cap the post-contact velocity so the contact cannot
        ; immediately manufacture a fast wall crash on the following frame.
        cmpa    #CAR_CRASH_SPEED
        blo     MoveCurrentCarCarImpactStoreSpeed
        lda     #CAR_CRASH_SPEED-1
MoveCurrentCarCarImpactStoreSpeed:
        sta     b,x
        ldb     CurrentCar
        ldx     #CarCollisionGrace
        lda     #CAR_HIT_GRACE_FRAMES
        sta     b,x
        ldb     CollisionOther
        sta     b,x
        lda     PhysicsDelta
        cmpa    #CAR_CRASH_SPEED
        blo     MoveCurrentCarProbeTrack
        jsr     SoundCrash
        lbra    MoveCurrentCarProbeTrack
MoveCurrentCarDone:
        rts

; Count down a straight presentation coast after a recorded finish. Race-end
; timing is based on the final-lap crossing, not on this visual delay.
TickCurrentCarFinishCoast:
        ldb     CurrentCar
        ldx     #CarFinishTimer
        tst     b,x
        beq     TickCurrentCarFinishCoastDone
        dec     b,x
        bne     TickCurrentCarFinishCoastDone
        ldx     #CarFinished
        lda     #1
        sta     b,x
        ldx     #CarSpeed
        clr     b,x
TickCurrentCarFinishCoastDone:
        rts

; Record human places on crossing. Solo ends on P1's finish. Multiplayer
; and attract heats continue until the third finisher.
RecordCurrentCarFinish:
        inc     RaceFinishCount
        ldb     CurrentCar
        cmpb    HumanCount
        bhs     RecordCurrentCarFinishCheckEnd
        ldx     #RacePosition
        lda     RaceFinishCount
        sta     b,x
        lda     HumanCount
        cmpa    #1
        beq     RecordCurrentCarFinishEndRace
RecordCurrentCarFinishCheckEnd:
        lda     RaceFinishCount
        cmpa    #RACE_FINISHERS_TO_END
        blo     RecordCurrentCarFinishDone
RecordCurrentCarFinishEndRace:
        lda     #RACE_PHASE_FINISHED
        sta     RacePhase
RecordCurrentCarFinishDone:
        rts

RollbackCurrentCarPosition:
        ldb     CurrentCar
        lslb
        ldx     #CarXFixed
        leax    b,x
        ldd     OldCarX
        std     ,x

        ldb     CurrentCar
        lslb
        ldx     #CarYFixed
        leax    b,x
        ldd     OldCarY
        std     ,x
        rts

TurnCurrentCarAfterTrackImpact:
        ldb     CurrentCar
        ldx     #CarHeading
        lda     FrameCounter
        adda    CurrentCar
        bita    #$01
        bne     TurnCurrentCarAfterTrackImpactLeft
        lda     b,x
        adda    #TRACK_IMPACT_TURN
        anda    #$0F
        sta     b,x
        rts
TurnCurrentCarAfterTrackImpactLeft:
        lda     b,x
        suba    #TRACK_IMPACT_TURN
        anda    #$0F
        sta     b,x
        rts

; Use the blocked footprint corners recorded by CheckCurrentCarTrack to point
; the car back into the road. Elevation-only feature collisions have no local
; corner normal and retain the deterministic impact turn as a fallback.
PointCurrentCarAwayFromTrackBorder:
        lda     TrackImpactHeading
        cmpa    #$FF
        beq     PointCurrentCarAwayFromTrackBorderFallback
        ldb     CurrentCar
        ldx     #CarHeading
        sta     b,x
        rts
PointCurrentCarAwayFromTrackBorderFallback:
        jmp     TurnCurrentCarAfterTrackImpact

; Authored recovery coordinates and headings provide deterministic centreline
; landings instead of preserving an edge-of-road gate crossing.
; U is twice the current car index for 16-bit arrays.
HumanWordOffset:
        clra
        ldb     CurrentCar
        lslb
        tfr     d,u
        rts

StorePlayerSafePosition:
        jsr     HumanWordOffset
        ldb     PlayerGateIndex,y
        lslb
        ldx     SelectedPlayerRecoveryXPointer
        ldd     b,x
        lslb
        rola
        lslb
        rola
        lslb
        rola
        std     PlayerSafeX,u

        ldb     PlayerGateIndex,y
        ldx     SelectedPlayerRecoveryYPointer
        lda     b,x
        tfr     a,b
        clra
        lslb
        rola
        lslb
        rola
        lslb
        rola
        std     PlayerSafeY,u
        ldb     PlayerGateIndex,y
        ldx     SelectedPlayerGateHeadingPointer
        lda     b,x
        sta     PlayerSafeHeading,y
        lda     CarLayer,y
        sta     PlayerSafeLayer,y
        rts

; Only an internal-speed 61-63 wall impact (the upper HUD-speed-7 range) burns
; at its last complete on-road footprint. A separate helicopter then enters
; from the farther screen edge, picks up the car, carries it to its latest
; centreline point, and exits by the nearer edge.
StartCurrentCarCrashRecovery:
        ; Signed velocity can wrap an unsigned coordinate through $FFFF at the
        ; top or left screen edge. Never animate from an off-screen address:
        ; use the known-safe landing point if a low-speed escape had already
        ; carried the current position outside.
        ldb     CurrentCar
        lslb
        stb     PhysicsDelta
        ldx     #CarXFixed
        leax    b,x
        ldd     ,x
        cmpd    #PLAYER_MAX_X_FIXED
        bls     StartCurrentCarCrashXReady
        ldb     PhysicsDelta
        ldu     #CarSafeXFixed
        leau    b,u
        ldd     ,u
        std     ,x
StartCurrentCarCrashXReady:
        ldb     PhysicsDelta
        ldx     #CarYFixed
        leax    b,x
        ldd     ,x
        cmpd    #PLAYER_MAX_Y_FIXED
        bls     StartCurrentCarCrashYReady
        ldb     PhysicsDelta
        ldu     #CarSafeYFixed
        leau    b,u
        ldd     ,u
        std     ,x
StartCurrentCarCrashYReady:
        ldb     CurrentCar
        ldx     #CarAirTimer
        clr     b,x
        ldx     #CarSpeed
        clr     b,x
        ldx     #CarCollisionGrace
        clr     b,x
        ldx     #CarTrackEscape
        clr     b,x
        ldx     #CarStuckTimer
        clr     b,x
        ldx     #CarCrashState
        lda     #PLAYER_CRASH_FLAME
        sta     b,x
        ldx     #CarCrashTimer
        lda     #PLAYER_CRASH_FLAME_FRAMES
        sta     b,x
        jsr     SoundCrash
        rts

UpdateCurrentCarCrashRecovery:
        ldb     CurrentCar
        ldx     #CarCrashState
        lda     b,x
        cmpa    #PLAYER_CRASH_FLAME
        beq     UpdateCurrentCarCrashFlame
        cmpa    #PLAYER_CRASH_HELICOPTER_ENTER
        beq     UpdateCurrentCarHelicopterEnter
        cmpa    #PLAYER_CRASH_HELICOPTER_CARRY
        lbeq    UpdateCurrentCarHelicopterCarry
        cmpa    #PLAYER_CRASH_HELICOPTER_EXIT
        lbeq    UpdateCurrentCarHelicopterExit
        clr     b,x
        rts

UpdateCurrentCarCrashFlame:
        ldx     #CarCrashTimer
        dec     b,x
        lbne    UpdateCurrentCarCrashDone
        jsr     StartCurrentCarHelicopterEntry
        rts

; Start horizontally outside the car's half of the circuit. The 8x8 aircraft
; first appears at the chosen edge and approaches just above the disabled car.
StartCurrentCarHelicopterEntry:
        ldb     CurrentCar
        lslb
        ldx     #CarYFixed
        leax    b,x
        ldd     ,x
        cmpd    #PLAYER_HELICOPTER_CARRY_OFFSET
        blo     StartCurrentCarHelicopterEntryYTop
        subd    #PLAYER_HELICOPTER_CARRY_OFFSET
        bra     StartCurrentCarHelicopterEntryStoreY
StartCurrentCarHelicopterEntryYTop:
        clra
        clrb
StartCurrentCarHelicopterEntryStoreY:
        pshs    d
        ldb     CurrentCar
        lslb
        ldx     #CarHelicopterYFixed
        leax    b,x
        puls    d
        std     ,x

        ldb     CurrentCar
        lslb
        ldx     #CarXFixed
        ldd     b,x
        cmpd    #PLAYER_HELICOPTER_CENTER_X
        bhs     StartCurrentCarHelicopterEntryFromLeft
        ldd     #PLAYER_MAX_X_FIXED
        bra     StartCurrentCarHelicopterEntryStoreX
StartCurrentCarHelicopterEntryFromLeft:
        clra
        clrb
StartCurrentCarHelicopterEntryStoreX:
        pshs    d
        ldb     CurrentCar
        lslb
        ldx     #CarHelicopterXFixed
        leax    b,x
        puls    d
        std     ,x

        ldb     CurrentCar
        ldx     #CarCrashState
        lda     #PLAYER_CRASH_HELICOPTER_ENTER
        sta     b,x
        ldx     #CarCrashTimer
        lda     #PLAYER_HELICOPTER_ENTER_FRAMES
        sta     b,x
        rts

UpdateCurrentCarHelicopterEnter:
        jsr     MoveCurrentHelicopterTowardCarX
        ldb     CurrentCar
        lslb
        ldx     #CarHelicopterXFixed
        leax    b,x
        ldu     #CarXFixed
        leau    b,u
        ldd     ,x
        cmpd    ,u
        beq     StartCurrentCarHelicopterCarry

        ldb     CurrentCar
        ldx     #CarCrashTimer
        dec     b,x
        lbne    UpdateCurrentCarCrashDone
        ; A bounded approach normally arrives first. Snap to the pickup point
        ; on timeout so a damaged coordinate can never strand the rescue.
        ldb     CurrentCar
        lslb
        ldx     #CarHelicopterXFixed
        leax    b,x
        ldu     #CarXFixed
        leau    b,u
        ldd     ,u
        std     ,x

StartCurrentCarHelicopterCarry:
        jsr     SyncCurrentHelicopterToCar
        ldb     CurrentCar
        ldx     #CarCrashState
        lda     #PLAYER_CRASH_HELICOPTER_CARRY
        sta     b,x
        ldx     #CarCrashTimer
        lda     #PLAYER_HELICOPTER_CARRY_FRAMES
        sta     b,x
        rts

UpdateCurrentCarHelicopterCarry:
        jsr     MoveCurrentCarRecoveryX
        jsr     MoveCurrentCarRecoveryY
        jsr     SyncCurrentHelicopterToCar
        ldb     CurrentCar
        lslb
        ldx     #CarXFixed
        leax    b,x
        ldu     #CarSafeXFixed
        leau    b,u
        ldd     ,x
        cmpd    ,u
        bne     UpdateCurrentCarHelicopterCarryTick
        ldb     CurrentCar
        lslb
        ldx     #CarYFixed
        leax    b,x
        ldu     #CarSafeYFixed
        leau    b,u
        ldd     ,x
        cmpd    ,u
        beq     StartCurrentCarHelicopterExit

UpdateCurrentCarHelicopterCarryTick:
        ldb     CurrentCar
        ldx     #CarCrashTimer
        dec     b,x
        lbne    UpdateCurrentCarCrashDone
        ; The bounded path normally lands before this timer expires. Snap to
        ; safety as a final guarantee that a car cannot remain out of play.
        ldb     CurrentCar
        lslb
        ldx     #CarXFixed
        leax    b,x
        ldu     #CarSafeXFixed
        leau    b,u
        ldd     ,u
        std     ,x
        ldb     CurrentCar
        lslb
        ldx     #CarYFixed
        leax    b,x
        ldu     #CarSafeYFixed
        leau    b,u
        ldd     ,u
        std     ,x
        jsr     SyncCurrentHelicopterToCar

StartCurrentCarHelicopterExit:
        ; The car has been dropped. Restore its road state now, but keep it
        ; locked and collision-free until the helicopter reaches an edge.
        ldb     CurrentCar
        ldx     #CarSafeHeading
        lda     b,x
        ldx     #CarHeading
        sta     b,x
        ldx     #CarSafeLayer
        lda     b,x
        ldx     #CarLayer
        sta     b,x
        ldx     #CarAirTimer
        clr     b,x
        ldx     #CarSpeed
        clr     b,x
        ldx     #CarTrackEscape
        clr     b,x
        ldx     #CarStuckTimer
        clr     b,x

        ldb     CurrentCar
        lslb
        ldx     #CarXFixed
        ldd     b,x
        cmpd    #PLAYER_HELICOPTER_CENTER_X
        bhs     StartCurrentCarHelicopterExitRight
        clra
        clrb
        bra     StartCurrentCarHelicopterExitStore
StartCurrentCarHelicopterExitRight:
        ldd     #PLAYER_MAX_X_FIXED
StartCurrentCarHelicopterExitStore:
        pshs    d
        ldb     CurrentCar
        lslb
        ldx     #CarHelicopterExitXFixed
        leax    b,x
        puls    d
        std     ,x

        ldb     CurrentCar
        ldx     #CarCrashState
        lda     #PLAYER_CRASH_HELICOPTER_EXIT
        sta     b,x
        ldx     #CarCrashTimer
        lda     #PLAYER_HELICOPTER_EXIT_FRAMES
        sta     b,x
        rts

UpdateCurrentCarHelicopterExit:
        ; Leave the aircraft visible on the edge for one frame, then unlock
        ; the dropped car on the following update.
        ldb     CurrentCar
        lslb
        ldx     #CarHelicopterXFixed
        leax    b,x
        ldu     #CarHelicopterExitXFixed
        leau    b,u
        ldd     ,x
        cmpd    ,u
        beq     FinishCurrentCarCrashRecovery
        jsr     MoveCurrentHelicopterTowardExitX
        ldb     CurrentCar
        ldx     #CarCrashTimer
        dec     b,x
        bne     UpdateCurrentCarCrashDone
        ldb     CurrentCar
        lslb
        ldx     #CarHelicopterXFixed
        leax    b,x
        ldu     #CarHelicopterExitXFixed
        leau    b,u
        ldd     ,u
        std     ,x
        rts

FinishCurrentCarCrashRecovery:
        ldb     CurrentCar
        ldx     #CarCrashState
        clr     b,x
        ldx     #CarCrashTimer
        clr     b,x

        ; Only the human car participates in directional gate latching.
        cmpb    HumanCount
        bhs     FinishCurrentCarCrashGrace
        clra
        tfr     d,y
        ; The landing point belongs to the gate immediately before the next
        ; expected gate. Keep it latched so landing does not look like a miss.
        lda     PlayerGateIndex,y
        bne     FinishCurrentCarCrashPreviousGate
        lda     #PLAYER_GATE_COUNT
FinishCurrentCarCrashPreviousGate:
        deca
        sta     PlayerGateZone,y
FinishCurrentCarCrashGrace:
        ldb     CurrentCar
        ldx     #CarCollisionGrace
        lda     #CAR_RECOVERY_GRACE_FRAMES
        sta     b,x
UpdateCurrentCarCrashDone:
        rts

; Keep the helicopter centred over the car with four lower car rows exposed,
; making the pickup and carried load readable in the compact 8x8 artwork.
SyncCurrentHelicopterToCar:
        ldb     CurrentCar
        lslb
        ldx     #CarXFixed
        leax    b,x
        ldu     #CarHelicopterXFixed
        leau    b,u
        ldd     ,x
        std     ,u

        ldb     CurrentCar
        lslb
        ldx     #CarYFixed
        leax    b,x
        ldu     #CarHelicopterYFixed
        leau    b,u
        ldd     ,x
        cmpd    #PLAYER_HELICOPTER_CARRY_OFFSET
        blo     SyncCurrentHelicopterYTop
        subd    #PLAYER_HELICOPTER_CARRY_OFFSET
        bra     SyncCurrentHelicopterYStore
SyncCurrentHelicopterYTop:
        clra
        clrb
SyncCurrentHelicopterYStore:
        std     ,u
        rts

MoveCurrentHelicopterTowardCarX:
        ldb     CurrentCar
        lslb
        ldx     #CarHelicopterXFixed
        leax    b,x
        ldu     #CarXFixed
        leau    b,u
        ldd     ,x
        cmpd    ,u
        beq     MoveCurrentHelicopterTowardCarXDone
        blo     MoveCurrentHelicopterTowardCarXIncrease
        cmpd    #PLAYER_HELICOPTER_STEP
        blo     MoveCurrentHelicopterTowardCarXLoadTarget
        subd    #PLAYER_HELICOPTER_STEP
        cmpd    ,u
        bhi     MoveCurrentHelicopterTowardCarXStore
MoveCurrentHelicopterTowardCarXLoadTarget:
        ldd     ,u
        bra     MoveCurrentHelicopterTowardCarXStore
MoveCurrentHelicopterTowardCarXIncrease:
        addd    #PLAYER_HELICOPTER_STEP
        cmpd    ,u
        blo     MoveCurrentHelicopterTowardCarXStore
        ldd     ,u
MoveCurrentHelicopterTowardCarXStore:
        std     ,x
MoveCurrentHelicopterTowardCarXDone:
        rts

MoveCurrentHelicopterTowardExitX:
        ldb     CurrentCar
        lslb
        ldx     #CarHelicopterXFixed
        leax    b,x
        ldu     #CarHelicopterExitXFixed
        leau    b,u
        ldd     ,x
        cmpd    ,u
        beq     MoveCurrentHelicopterTowardExitXDone
        blo     MoveCurrentHelicopterTowardExitXIncrease
        cmpd    #PLAYER_HELICOPTER_STEP
        blo     MoveCurrentHelicopterTowardExitXLoadTarget
        subd    #PLAYER_HELICOPTER_STEP
        cmpd    ,u
        bhi     MoveCurrentHelicopterTowardExitXStore
MoveCurrentHelicopterTowardExitXLoadTarget:
        ldd     ,u
        bra     MoveCurrentHelicopterTowardExitXStore
MoveCurrentHelicopterTowardExitXIncrease:
        addd    #PLAYER_HELICOPTER_STEP
        cmpd    ,u
        blo     MoveCurrentHelicopterTowardExitXStore
        ldd     ,u
MoveCurrentHelicopterTowardExitXStore:
        std     ,x
MoveCurrentHelicopterTowardExitXDone:
        rts

MoveCurrentCarRecoveryX:
        ldb     CurrentCar
        lslb
        ldx     #CarXFixed
        leax    b,x
        ldu     #CarSafeXFixed
        leau    b,u
        ldd     ,x
        cmpd    ,u
        beq     MoveCurrentCarRecoveryXDone
        blo     MoveCurrentCarRecoveryXIncrease
        cmpd    #PLAYER_HELICOPTER_STEP
        blo     MoveCurrentCarRecoveryXLoadTarget
        subd    #PLAYER_HELICOPTER_STEP
        cmpd    ,u
        bhi     MoveCurrentCarRecoveryXStore
MoveCurrentCarRecoveryXLoadTarget:
        ldd     ,u
        bra     MoveCurrentCarRecoveryXStore
MoveCurrentCarRecoveryXIncrease:
        addd    #PLAYER_HELICOPTER_STEP
        cmpd    ,u
        blo     MoveCurrentCarRecoveryXStore
        ldd     ,u
MoveCurrentCarRecoveryXStore:
        std     ,x
MoveCurrentCarRecoveryXDone:
        rts

MoveCurrentCarRecoveryY:
        ldb     CurrentCar
        lslb
        ldx     #CarYFixed
        leax    b,x
        ldu     #CarSafeYFixed
        leau    b,u
        ldd     ,x
        cmpd    ,u
        beq     MoveCurrentCarRecoveryYDone
        blo     MoveCurrentCarRecoveryYIncrease
        cmpd    #PLAYER_HELICOPTER_STEP
        blo     MoveCurrentCarRecoveryYLoadTarget
        subd    #PLAYER_HELICOPTER_STEP
        cmpd    ,u
        bhi     MoveCurrentCarRecoveryYStore
MoveCurrentCarRecoveryYLoadTarget:
        ldd     ,u
        bra     MoveCurrentCarRecoveryYStore
MoveCurrentCarRecoveryYIncrease:
        addd    #PLAYER_HELICOPTER_STEP
        cmpd    ,u
        blo     MoveCurrentCarRecoveryYStore
        ldd     ,u
MoveCurrentCarRecoveryYStore:
        std     ,x
MoveCurrentCarRecoveryYDone:
        rts

; Output: PhysicsPixelX/PhysicsPixelY = integer top-left for CurrentCar.
GetCurrentCarPixel:
        ldb     CurrentCar
        lslb
        stb     PhysicsDelta
        ldx     #CarXFixed
        ldd     b,x
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        std     PhysicsPixelX

        ldx     #CarYFixed
        ldb     PhysicsDelta
        ldd     b,x
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        stb     PhysicsPixelY
        rts

; Elevation state is inferred at the authored ramp approaches. Steering,
; traffic, and track collision pause until the fixed airborne arc lands.
UpdateCurrentCarFeatures:
        lda     TrackIndex
        cmpa    #CIRCUIT_VERTICAL_RAMP_INDEX
        beq     UpdateCurrentCarVerticalRamp
        cmpa    #CIRCUIT_RAMP_INDEX
        beq     UpdateCurrentCarRamp
        rts

; Singapore launches north/south across its horizontal crossing. The two
; approach zones share the horizontal jump's speed and airtime contract.
UpdateCurrentCarVerticalRamp:
        ldb     CurrentCar
        ldx     #CarAirTimer
        tst     b,x
        bne     UpdateCurrentCarFeatureDone
        jsr     GetCurrentCarPixel
        ldd     PhysicsPixelX
        cmpd    #VERTICAL_RAMP_X_MIN
        blo     UpdateCurrentCarFeatureDone
        cmpd    #VERTICAL_RAMP_X_MAX+1
        bhs     UpdateCurrentCarFeatureDone

        lda     PhysicsPixelY
        cmpa    #VERTICAL_RAMP_SOUTH_TRIGGER_Y_MIN
        blo     UpdateCurrentCarVerticalRampCheckNorth
        cmpa    #VERTICAL_RAMP_SOUTH_TRIGGER_Y_MAX+1
        bhs     UpdateCurrentCarFeatureDone
        ldb     CurrentCar
        ldx     #CarHeading
        lda     b,x
        suba    #10
        cmpa    #5
        bhs     UpdateCurrentCarFeatureDone
        lda     #12
        sta     b,x
        bra     LaunchCurrentCar

UpdateCurrentCarVerticalRampCheckNorth:
        cmpa    #VERTICAL_RAMP_NORTH_TRIGGER_Y_MIN
        blo     UpdateCurrentCarFeatureDone
        cmpa    #VERTICAL_RAMP_NORTH_TRIGGER_Y_MAX+1
        bhs     UpdateCurrentCarFeatureDone
        ldb     CurrentCar
        ldx     #CarHeading
        lda     b,x
        suba    #2
        cmpa    #5
        bhs     UpdateCurrentCarFeatureDone
        lda     #4
        sta     b,x
        bra     LaunchCurrentCar

UpdateCurrentCarFeatureDone:
        rts

; The ramp accepts a committed east/west approach. Once launched, steering and
; AI corrections pause and the car crosses the genuinely blocked map cells.
UpdateCurrentCarRamp:
        ldb     CurrentCar
        ldx     #CarAirTimer
        tst     b,x
        bne     UpdateCurrentCarFeatureDone
        jsr     GetCurrentCarPixel
        lda     PhysicsPixelY
        cmpa    #RAMP_TRIGGER_Y_MIN
        blo     UpdateCurrentCarFeatureDone
        cmpa    #RAMP_TRIGGER_Y_MAX+1
        bhs     UpdateCurrentCarFeatureDone

        ldd     PhysicsPixelX
        cmpd    #RAMP_WEST_TRIGGER_X_MIN
        blo     UpdateCurrentCarRampCheckEast
        cmpd    #RAMP_WEST_TRIGGER_X_MAX+1
        bhs     UpdateCurrentCarFeatureDone
        ldb     CurrentCar
        ldx     #CarHeading
        lda     b,x
        suba    #6
        cmpa    #5
        bhs     UpdateCurrentCarFeatureDone
        lda     #8
        sta     b,x
        bra     LaunchCurrentCar

UpdateCurrentCarRampCheckEast:
        cmpd    #RAMP_EAST_TRIGGER_X_MIN
        blo     UpdateCurrentCarFeatureDone
        cmpd    #RAMP_EAST_TRIGGER_X_MAX+1
        bhs     UpdateCurrentCarFeatureDone
        ldb     CurrentCar
        ldx     #CarHeading
        lda     b,x
        cmpa    #3
        blo     UpdateCurrentCarRampEast
        cmpa    #14
        blo     UpdateCurrentCarFeatureDone
UpdateCurrentCarRampEast:
        clr     b,x

LaunchCurrentCar:
        ldb     CurrentCar
        ldx     #CarSpeed
        lda     b,x
        cmpa    #RAMP_LAUNCH_SPEED
        bhs     LaunchCurrentCarSpeedReady
        lda     #RAMP_LAUNCH_SPEED
        sta     b,x
LaunchCurrentCarSpeedReady:
        ldx     #CarAirTimer
        lda     #RAMP_AIR_FRAMES
        sta     b,x
        ldx     #CarLayer
        clr     b,x
        rts

; Carry set when any corner of the 8x8 footprint leaves the road. All four
; probes are retained as a mask so low-speed rollback can face away from the
; contacted border and make resuming the race immediate.
CheckCurrentCarTrack:
        clr     TrackFeatureBlocked
        clr     TrackBlockedCorners
        lda     #$FF
        sta     TrackImpactHeading
        jsr     GetCurrentCarPixel
        lda     TrackIndex
        cmpa    #CIRCUIT_RAMP_INDEX
        bne     CheckCurrentCarTrackProbeTopLeft
        jsr     MarkRampGapFootprint
CheckCurrentCarTrackProbeTopLeft:
        ldx     PhysicsPixelX
        ldb     PhysicsPixelY
        jsr     ProbeTrackPixel
        bcc     CheckCurrentCarTrackProbeTopRight
        lda     TrackBlockedCorners
        ora     #$01
        sta     TrackBlockedCorners

CheckCurrentCarTrackProbeTopRight:
        ldx     PhysicsPixelX
        leax    7,x
        ldb     PhysicsPixelY
        jsr     ProbeTrackPixel
        bcc     CheckCurrentCarTrackProbeBottomLeft
        lda     TrackBlockedCorners
        ora     #$02
        sta     TrackBlockedCorners

CheckCurrentCarTrackProbeBottomLeft:
        ldx     PhysicsPixelX
        ldb     PhysicsPixelY
        addb    #7
        jsr     ProbeTrackPixel
        bcc     CheckCurrentCarTrackProbeBottomRight
        lda     TrackBlockedCorners
        ora     #$04
        sta     TrackBlockedCorners

CheckCurrentCarTrackProbeBottomRight:
        ldx     PhysicsPixelX
        leax    7,x
        ldb     PhysicsPixelY
        addb    #7
        jsr     ProbeTrackPixel
        bcc     CheckCurrentCarTrackCornersReady
        lda     TrackBlockedCorners
        ora     #$08
        sta     TrackBlockedCorners

CheckCurrentCarTrackCornersReady:
        tst     TrackBlockedCorners
        bne     CheckCurrentCarTrackBlocked
        jsr     CheckCurrentCarFeatureTrack
        rts
CheckCurrentCarTrackBlocked:
        jsr     SelectCurrentCarTrackImpactHeading
        orcc    #$01
        rts

; Most masks have a direct inward normal. Opposite-corner masks describe a
; diagonal ribbon, so retain the forward of its two open directions. If every
; corner is blocked, reverse the attempted bearing as the safest escape.
SelectCurrentCarTrackImpactHeading:
        ldb     TrackBlockedCorners
        cmpb    #$06
        beq     SelectCurrentCarTrackDiagonalNorthWestSouthEast
        cmpb    #$09
        beq     SelectCurrentCarTrackDiagonalNorthEastSouthWest
        cmpb    #$0F
        beq     SelectCurrentCarTrackReverse
        ldx     #TrackImpactHeadingByCorners
        lda     b,x
        sta     TrackImpactHeading
        rts

SelectCurrentCarTrackDiagonalNorthWestSouthEast:
        ldb     CurrentCar
        ldx     #CarHeading
        lda     b,x
        cmpa    #6
        blo     SelectCurrentCarTrackStoreSouthEast
        cmpa    #14
        bhs     SelectCurrentCarTrackStoreSouthEast
        lda     #10
        bra     SelectCurrentCarTrackStoreHeading
SelectCurrentCarTrackStoreSouthEast:
        lda     #2
        bra     SelectCurrentCarTrackStoreHeading

SelectCurrentCarTrackDiagonalNorthEastSouthWest:
        ldb     CurrentCar
        ldx     #CarHeading
        lda     b,x
        cmpa    #2
        blo     SelectCurrentCarTrackStoreNorthEast
        cmpa    #10
        bhs     SelectCurrentCarTrackStoreNorthEast
        lda     #6
        bra     SelectCurrentCarTrackStoreHeading
SelectCurrentCarTrackStoreNorthEast:
        lda     #14
        bra     SelectCurrentCarTrackStoreHeading

SelectCurrentCarTrackReverse:
        ldb     CurrentCar
        ldx     #CarHeading
        lda     b,x
        adda    #8
        anda    #$0F
SelectCurrentCarTrackStoreHeading:
        sta     TrackImpactHeading
        rts

; The ramp gap is blocked in the base map. Mark it as a hard feature collision
; so the ordinary low-speed curb escape cannot drive across it on the ground.
MarkRampGapFootprint:
        ldd     PhysicsPixelX
        cmpd    #RAMP_GAP_X_MAX+1
        bhs     MarkRampGapFootprintDone
        addd    #CAR_SPRITE_WIDTH-1
        cmpd    #RAMP_GAP_X_MIN
        blo     MarkRampGapFootprintDone
        lda     PhysicsPixelY
        cmpa    #RAMP_GAP_Y_MAX+1
        bhs     MarkRampGapFootprintDone
        adda    #CAR_SPRITE_HEIGHT-1
        cmpa    #RAMP_GAP_Y_MIN
        blo     MarkRampGapFootprintDone
        lda     #1
        sta     TrackFeatureBlocked
MarkRampGapFootprintDone:
        rts

; Carry set when a non-airborne car tries to drive north/south through the
; Singapore crossing. East/west traffic remains on the ground route.
CheckCurrentCarFeatureTrack:
        lda     TrackIndex
        cmpa    #CIRCUIT_VERTICAL_RAMP_INDEX
        bne     CheckCurrentCarFeatureClear
        ldd     PhysicsPixelX
        cmpd    #VERTICAL_RAMP_GAP_X_MAX+1
        bhs     CheckCurrentCarFeatureClear
        addd    #CAR_SPRITE_WIDTH-1
        cmpd    #VERTICAL_RAMP_GAP_X_MIN
        blo     CheckCurrentCarFeatureClear

        lda     PhysicsPixelY
        cmpa    #VERTICAL_RAMP_GAP_Y_MAX+1
        bhs     CheckCurrentCarFeatureClear
        adda    #CAR_SPRITE_HEIGHT-1
        cmpa    #VERTICAL_RAMP_GAP_Y_MIN
        blo     CheckCurrentCarFeatureClear

        ; Headings 3-5 and 11-13 are primarily vertical. They must have
        ; launched from an approach ramp before entering the shared crossing.
        ldb     CurrentCar
        ldx     #CarHeading
        lda     b,x
        cmpa    #3
        blo     CheckCurrentCarFeatureClear
        cmpa    #6
        blo     CheckCurrentCarFeatureBlocked
        cmpa    #11
        blo     CheckCurrentCarFeatureClear
        cmpa    #14
        bhs     CheckCurrentCarFeatureClear
CheckCurrentCarFeatureBlocked:
        lda     #1
        sta     TrackFeatureBlocked
        orcc    #$01
        rts
CheckCurrentCarFeatureClear:
        andcc   #$FE
        rts

; Carry set when the current 8x8 fixed-point footprint overlaps another solid
; car. Impact grace makes both participants temporarily non-blocking to cars
; while track collision remains active, giving AI steering room to separate
; a pair instead of repeatedly rolling it back at the same curb.
CheckCurrentCarCars:
        ldb     CurrentCar
        ldx     #CarCollisionGrace
        tst     b,x
        lbne    CheckCurrentCarCarsClear
        ldx     #CarAirTimer
        tst     b,x
        lbne    CheckCurrentCarCarsClear
        ldb     CurrentCar
        lslb
        ldx     #CarXFixed
        ldd     b,x
        std     CollisionCurrentX
        ldb     CurrentCar
        lslb
        ldx     #CarYFixed
        ldd     b,x
        std     CollisionCurrentY

        clr     CollisionOther
CheckCurrentCarCarsNext:
        lda     CollisionOther
        cmpa    CurrentCar
        beq     CheckCurrentCarCarsSkip

        ldb     CollisionOther
        ldx     #CarFinished
        tst     b,x
        bne     CheckCurrentCarCarsSkip
        ldx     #CarCollisionGrace
        tst     b,x
        bne     CheckCurrentCarCarsSkip
        ldx     #CarCrashState
        tst     b,x
        bne     CheckCurrentCarCarsSkip
        ldb     CollisionOther
        ldx     #CarAirTimer
        tst     b,x
        bne     CheckCurrentCarCarsSkip
        ldx     #CarFinishTimer
        tst     b,x
        bne     CheckCurrentCarCarsSkip
        ldx     #CarLayer
        lda     b,x
        ldb     CurrentCar
        cmpa    b,x
        bne     CheckCurrentCarCarsSkip

        ldb     CollisionOther
        lslb
        ldx     #CarXFixed
        leax    b,x
        ldd     CollisionCurrentX
        subd    ,x
        bpl     CheckCurrentCarCarsXPositive
        coma
        comb
        addd    #1
CheckCurrentCarCarsXPositive:
        cmpd    #CAR_SPRITE_WIDTH*8
        bhs     CheckCurrentCarCarsSkip

        ldb     CollisionOther
        lslb
        ldx     #CarYFixed
        leax    b,x
        ldd     CollisionCurrentY
        subd    ,x
        bpl     CheckCurrentCarCarsYPositive
        coma
        comb
        addd    #1
CheckCurrentCarCarsYPositive:
        cmpd    #CAR_SPRITE_HEIGHT*8
        bhs     CheckCurrentCarCarsSkip
        orcc    #$01
        rts

CheckCurrentCarCarsSkip:
        inc     CollisionOther
        lda     CollisionOther
        cmpa    #CAR_COUNT
        blo     CheckCurrentCarCarsNext
CheckCurrentCarCarsClear:
        andcc   #$FE
        rts

; Per-circuit ordered, directional gates prevent shortcuts and reverse laps.
; A later gate reports skipped checkpoints, while older non-adjacent zones are
; ignored because undivided road can cross them again.
; A gate remains latched until the player leaves its zone.
UpdatePlayerLap:
        lda     RacePhase
        cmpa    #RACE_PHASE_ACTIVE
        lbne    UpdatePlayerLapDone
        tst     AttractMode
        lbne    UpdatePlayerLapDone
        tst     CarFinished,y
        lbne    UpdatePlayerLapDone
        tst     PlayerCrashState,y
        lbne    UpdatePlayerLapDone
        tst     CarAirTimer,y
        lbne    UpdatePlayerLapDone
        tst     CarFinishTimer,y
        lbne    UpdatePlayerLapDone
        ; Low-speed wall contact may intentionally leave one corner off-road.
        ; Do not award a gate until the complete footprint is back on asphalt.
        jsr     CheckCurrentCarTrack
        lbcs    UpdatePlayerLapDone

        jsr     FindPlayerGateZone
        cmpa    #PLAYER_GATE_NO_ZONE
        bne     UpdatePlayerGateInside
        ; A gate can sit directly on a sharp corner. Let the player adopt its
        ; authored forward heading anywhere inside the zone, and report a
        ; wrong-way crossing only after leaving it without acceptance.
        ldb     PlayerGateZone,y
        cmpb    PlayerGateIndex,y
        lbeq    UpdatePlayerGateLeaveWrongDirection

        ; Leaving the most recently accepted gate must still be forward. This
        ; catches a U-turn made inside the zone before it can reach an older
        ; checkpoint through an undivided branch.
        lda     PlayerGateIndex,y
        bne     UpdatePlayerGateLeavePreviousReady
        lda     #PLAYER_GATE_COUNT
UpdatePlayerGateLeavePreviousReady:
        deca
        cmpa    PlayerGateZone,y
        bne     UpdatePlayerGateLeaveCheckRecross
        ldb     PlayerGateZone,y
        jsr     CheckPlayerGateDirectionByIndex
        lbcc    UpdatePlayerGateLeaveWrongDirection
        bra     UpdatePlayerGateClearZone

UpdatePlayerGateLeaveCheckRecross:
        ; Monaco legally brushes gate 3 on its upper return lane while waiting
        ; for gate 5. Require the opposite of gate 3's authored first-pass
        ; direction both on entry and exit so the exception cannot become a
        ; repeatable loop between gates 3 and 4.
        ldb     TrackIndex
        ldx     #CircuitPlayerRecrossExpectedGate
        lda     b,x
        cmpa    PlayerGateIndex,y
        bne     UpdatePlayerGateClearZone
        ldx     #CircuitPlayerRecrossAllowedGate
        lda     b,x
        cmpa    PlayerGateZone,y
        bne     UpdatePlayerGateClearZone
        ldb     PlayerGateZone,y
        jsr     CheckPlayerGateReverseDirectionByIndex
        bcs     UpdatePlayerGateClearZone
UpdatePlayerGateLeaveWrongDirection:
        ; Preserve the gate identity while clearing the occupancy latch. Entry
        ; and exit checks for one gate must count as one wrong checkpoint.
        ldb     PlayerGateZone,y
        lda     #PLAYER_GATE_NO_ZONE
        sta     PlayerGateZone,y
        tfr     b,a
        lbra    RecordPlayerGateWrongDirection
UpdatePlayerGateClearZone:
        lda     #PLAYER_GATE_NO_ZONE
        sta     PlayerGateZone,y
        lbra    UpdatePlayerLapDone

UpdatePlayerGateInside:
        cmpa    PlayerGateZone,y
        beq     UpdatePlayerGateHeld
        sta     PlayerGateZone,y
        cmpa    PlayerGateIndex,y
        beq     UpdatePlayerGateCheckDirection

        ; The immediately previous gate is still occupied just after it is
        ; accepted.  Ignore it while moving forward, but a reverse re-entry is
        ; an unambiguous wrong-way signal.
        lda     PlayerGateIndex,y
        bne     UpdatePlayerGatePreviousReady
        lda     #PLAYER_GATE_COUNT
UpdatePlayerGatePreviousReady:
        deca
        cmpa    PlayerGateZone,y
        bne     UpdatePlayerGateCheckSkipped
        ldb     PlayerGateZone,y
        jsr     CheckPlayerGateDirectionByIndex
        lbcc    UpdatePlayerGateWrongDirection
        lbra    UpdatePlayerLapDone

UpdatePlayerGateCheckSkipped:
        ; Every other gate is out of order, whether its number is newer or
        ; older. This catches wraparound loops such as Suzuka's lower-junction
        ; shortcut. Monaco's legal upper return is the one authored recross.
        ldb     TrackIndex
        ldx     #CircuitPlayerRecrossExpectedGate
        lda     b,x
        cmpa    PlayerGateIndex,y
        lbne    UpdatePlayerGateWrongDirection
        ldx     #CircuitPlayerRecrossAllowedGate
        lda     b,x
        cmpa    PlayerGateZone,y
        lbne    UpdatePlayerGateWrongDirection
        ldb     PlayerGateZone,y
        jsr     CheckPlayerGateReverseDirectionByIndex
        lbcc    UpdatePlayerGateWrongDirection
        lbra    UpdatePlayerLapDone

UpdatePlayerGateCheckDirection:
        jsr     CheckPlayerGateDirection
        lbcc    UpdatePlayerLapDone
        bra     UpdatePlayerGateAccepted

UpdatePlayerGateHeld:
        ; Permit a checkpoint centred on a corner once the player adopts its
        ; legal exit direction, without flashing a warning on the approach.
        cmpa    PlayerGateIndex,y
        lbne    UpdatePlayerLapDone
        jsr     CheckPlayerGateDirection
        lbcc    UpdatePlayerLapDone

UpdatePlayerGateAccepted:
        ; Any valid forward checkpoint breaks a consecutive wrong-way sequence.
        clr     PlayerWrongDirectionCount,y
        lda     #PLAYER_GATE_NO_ZONE
        sta     PlayerWrongDirectionGate,y
        ; A passed gate becomes the player's next collision recovery point.
        ; The current position has already passed the complete road-footprint
        ; test in MoveCurrentCar.
        jsr     StorePlayerSafePosition
        ldb     PlayerGateIndex,y
        ldx     #PlayerCheckpointProgress
        lda     b,x
        sta     CarCheckpoint,y
        inc     PlayerGateIndex,y
        lda     PlayerGateIndex,y
        cmpa    #PLAYER_GATE_COUNT
        blo     UpdatePlayerLapDone

        clr     PlayerGateIndex,y
        jsr     RecordPlayerLapTime
        inc     CarLap,y
        lda     CarLap,y
        cmpa    #RACE_LAPS
        blo     UpdatePlayerLapDone
        lda     #RACE_LAPS
        sta     CarLap,y
        lda     #CAR_FINISH_COAST_FRAMES
        sta     CarFinishTimer,y
        jsr     CommitPlayerLapRecord
        jsr     RecordCurrentCarFinish
        bra     UpdatePlayerLapDone

UpdatePlayerGateWrongDirection:
        lda     PlayerGateZone,y
RecordPlayerGateWrongDirection:
        cmpa    #PLAYER_GATE_NO_ZONE
        beq     UpdatePlayerLapDone
        cmpa    PlayerWrongDirectionGate,y
        beq     UpdatePlayerLapDone
        sta     PlayerWrongDirectionGate,y
        inc     PlayerWrongDirectionCount,y
        lda     PlayerWrongDirectionCount,y
        cmpa    #WRONG_DIRECTION_CHECKPOINTS
        blo     UpdatePlayerLapDone
        ; Saturate the sequence so each further distinct wrong checkpoint can
        ; refresh the warning without allowing the byte counter to wrap.
        lda     #WRONG_DIRECTION_CHECKPOINTS
        sta     PlayerWrongDirectionCount,y
        lda     #WRONG_DIRECTION_FRAMES
        sta     PlayerWarningTimer,y
UpdatePlayerLapDone:
        rts

; Keep a provisional best for this heat. It becomes record-eligible only if
; the player completes lap three before the three-finisher or timeout ending.
RecordPlayerLapTime:
        jsr     HumanWordOffset
        ldd     RaceBestLapTime,u
        beq     RecordPlayerLapTimeStore
        cmpd    PlayerLapTime,u
        bls     RecordPlayerLapTimeReset
RecordPlayerLapTimeStore:
        ldd     PlayerLapTime,u
        std     RaceBestLapTime,u
RecordPlayerLapTimeReset:
        clr     PlayerLapTime,u
        clr     PlayerLapTime+1,u
        rts

; Called only from the player's final-lap path. A fourth-place interruption or
; timeout never reaches here, so an unfinished heat cannot set a record.
CommitPlayerLapRecord:
        jsr     HumanWordOffset
        ldb     TrackIndex
        lslb
        ldx     #CircuitLapRecords
        leax    b,x
        ldd     ,x
        beq     CommitPlayerLapRecordStore
        cmpd    RaceBestLapTime,u
        bls     CommitPlayerLapRecordDone
CommitPlayerLapRecordStore:
        ldd     RaceBestLapTime,u
        std     ,x
CommitPlayerLapRecordDone:
        rts

; Return A = gate zone containing the player, or PLAYER_GATE_NO_ZONE.
FindPlayerGateZone:
        clr     PlayerGateProbe
FindPlayerGateZoneNext:
        jsr     CheckPlayerGateZone
        bcs     FindPlayerGateZoneFound
        inc     PlayerGateProbe
        lda     PlayerGateProbe
        cmpa    #PLAYER_GATE_COUNT
        blo     FindPlayerGateZoneNext
        lda     #PLAYER_GATE_NO_ZONE
        rts
FindPlayerGateZoneFound:
        lda     PlayerGateProbe
        rts

; Carry set when PhysicsPixelX/Y lies within PlayerGateProbe's gate rectangle.
        ifdef   CLASSIC_TRACKS
CheckPlayerGateZone:
        ldb     PlayerGateProbe
        lslb
        ldx     SelectedPlayerGateXPointer
        ldd     b,x
        subd    PhysicsPixelX
        bpl     CheckPlayerGateZoneXPositive
        coma
        comb
        addd    #1
CheckPlayerGateZoneXPositive:
        pshs    d
        lda     PlayerGateProbe
        cmpa    #PLAYER_GATE_COUNT-1
        puls    d
        bne     CheckPlayerGateZoneBroadX
        cmpd    #PLAYER_FINISH_GATE_RADIUS_X
        bhs     CheckPlayerGateZoneOutside
        bra     CheckPlayerGateZoneCheckY
CheckPlayerGateZoneBroadX:
        cmpd    #PLAYER_GATE_RADIUS_X
        bhs     CheckPlayerGateZoneOutside

CheckPlayerGateZoneCheckY:
        ldb     PlayerGateProbe
        ldx     SelectedPlayerGateYPointer
        lda     b,x
        tfr     a,b
        clra
        subb    PhysicsPixelY
        sbca    #0
        bpl     CheckPlayerGateZoneYPositive
        coma
        comb
        addd    #1
CheckPlayerGateZoneYPositive:
        cmpd    #PLAYER_GATE_RADIUS_Y
        bhs     CheckPlayerGateZoneOutside
        else
CheckPlayerGateZone:
        lda     #WIDE_GATE_BOUNDS_SIZE
        ldb     PlayerGateProbe
        mul
        ldx     SelectedPlayerGateBoundsPointer
        leax    d,x
        ldd     PhysicsPixelX
        cmpd    ,x
        blo     CheckPlayerGateZoneOutside
        cmpd    2,x
        bhi     CheckPlayerGateZoneOutside
        lda     PhysicsPixelY
        cmpa    4,x
        blo     CheckPlayerGateZoneOutside
        cmpa    5,x
        bhi     CheckPlayerGateZoneOutside
        endc
        orcc    #$01
        rts
CheckPlayerGateZoneOutside:
        andcc   #$FE
        rts

; Carry set when the car faces within three of the sixteen heading steps
; (67.5 degrees) of the active gate's authored forward direction.
CheckPlayerGateDirection:
        ldb     PlayerGateIndex,y
CheckPlayerGateDirectionByIndex:
        ldx     SelectedPlayerGateHeadingPointer
        lda     CarHeading,y
        suba    b,x
        anda    #$0F
        bra     CheckPlayerGateDirectionDifference

; Carry set when the player traverses a gate in the opposite authored
; direction. Used only by an explicitly allowed shared-pavement recross.
CheckPlayerGateReverseDirectionByIndex:
        ldx     SelectedPlayerGateHeadingPointer
        lda     CarHeading,y
        suba    b,x
        suba    #8
        anda    #$0F
CheckPlayerGateDirectionDifference:
        cmpa    #4
        blo     CheckPlayerGateDirectionValid
        cmpa    #13
        bhs     CheckPlayerGateDirectionValid
        andcc   #$FE
        rts
CheckPlayerGateDirectionValid:
        orcc    #$01
        rts

; Freeze crossing order for finishers. For a timeout, rank unfinished
; cars by lap and checkpoint, breaking exact ties by starting-grid slot.
UpdateRacePosition:
        lda     CarLap,y
        cmpa    #RACE_LAPS
        bhs     UpdateRacePositionDone
        lda     #1
        sta     RacePosition,y
        clrb
UpdateRacePositionNext:
        ldx     #CarLap
        lda     b,x
        cmpa    CarLap,y
        bhi     UpdateRacePositionAhead
        blo     UpdateRacePositionSkip
        ldx     #CarCheckpoint
        lda     b,x
        cmpa    CarCheckpoint,y
        bhi     UpdateRacePositionAhead
        blo     UpdateRacePositionSkip
        cmpb    CurrentCar
        bhs     UpdateRacePositionSkip
UpdateRacePositionAhead:
        inc     RacePosition,y
UpdateRacePositionSkip:
        incb
        cmpb    #CAR_COUNT
        blo     UpdateRacePositionNext
UpdateRacePositionDone:
        rts
