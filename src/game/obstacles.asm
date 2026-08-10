;==============================================================================
; Randomized persistent oil spills
;==============================================================================

InitRaceObstacles:
        clra
        ldx     #CarObstacleCooldown
        ldb     #CAR_COUNT
InitRaceObstaclesClearCooldown:
        sta     ,x+
        decb
        bne     InitRaceObstaclesClearCooldown

        ldb     TrackIndex
        lslb
        ldx     #CircuitObstacleCandidateXPointers
        ldd     b,x
        std     ObstacleCandidateXPointer
        ldb     TrackIndex
        lslb
        ldx     #CircuitObstacleCandidateYPointers
        ldd     b,x
        std     ObstacleCandidateYPointer

        jsr     AdvanceAttractRandom
        lda     AttractRandom
        anda    #OBSTACLE_CANDIDATE_MASK
        sta     ObstacleCandidateIndex
        jsr     AdvanceAttractRandom
        lda     AttractRandom
        anda    #$06
        ora     #$01
        sta     ObstacleCandidateStep
        clr     ObstacleBuildIndex

InitRaceObstaclesNext:
        ldb     ObstacleCandidateIndex
        ldx     ObstacleCandidateXPointer
        lda     b,x
        ldb     ObstacleBuildIndex
        ldx     #ObstacleColumn
        sta     b,x

        ldb     ObstacleCandidateIndex
        ldx     ObstacleCandidateYPointer
        lda     b,x
        ldb     ObstacleBuildIndex
        ldx     #ObstacleRow
        sta     b,x

        lda     ObstacleCandidateIndex
        adda    ObstacleCandidateStep
        anda    #OBSTACLE_CANDIDATE_MASK
        sta     ObstacleCandidateIndex
        inc     ObstacleBuildIndex
        lda     ObstacleBuildIndex
        cmpa    #OBSTACLE_COUNT
        blo     InitRaceObstaclesNext
        rts

; Draw all oil-spill cells after the ordinary track overlays.
DrawRaceObstacles:
        clr     ObstacleBuildIndex
DrawRaceObstaclesNext:
        ldb     ObstacleBuildIndex
        ldx     #ObstacleColumn
        lda     b,x
        ldx     #ObstacleRow
        ldb     b,x
        jsr     DrawStaticTrackCell
        inc     ObstacleBuildIndex
        lda     ObstacleBuildIndex
        cmpa    #OBSTACLE_COUNT
        blo     DrawRaceObstaclesNext
        rts

; Carry set with U/DrawCellColor selected when RenderColumn/Row contains an
; oil spill. Called by static-cell restoration as well as initial drawing.
SelectObstacleCell:
        clr     ObstacleProbeIndex
SelectObstacleCellNext:
        ldb     ObstacleProbeIndex
        ldx     #ObstacleColumn
        lda     b,x
        cmpa    RenderColumn
        bne     SelectObstacleCellSkip
        ldx     #ObstacleRow
        lda     b,x
        cmpa    RenderRow
        bne     SelectObstacleCellSkip

        lda     #COLOR_OIL
        sta     DrawCellColor
        ldu     #CellOil
        orcc    #$01
        rts

SelectObstacleCellSkip:
        inc     ObstacleProbeIndex
        lda     ObstacleProbeIndex
        cmpa    #OBSTACLE_COUNT
        blo     SelectObstacleCellNext
        andcc   #$FE
        rts

; Apply an oil spill only when the car centre enters its cell. It rotates the
; bearing left or right while preserving velocity.
CheckCurrentCarObstacles:
        ldb     CurrentCar
        ldx     #CarSpeed
        tst     b,x
        lbeq    CheckCurrentCarObstaclesDone

        jsr     GetCurrentCarPixel
        ldd     PhysicsPixelX
        addd    #CAR_SPRITE_WIDTH/2
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        stb     ObstacleProbeColumn
        lda     PhysicsPixelY
        adda    #CAR_SPRITE_HEIGHT/2
        lsra
        lsra
        lsra
        sta     ObstacleProbeRow

        clr     ObstacleProbeIndex
CheckCurrentCarObstaclesNext:
        ldb     ObstacleProbeIndex
        ldx     #ObstacleColumn
        lda     b,x
        cmpa    ObstacleProbeColumn
        bne     CheckCurrentCarObstaclesSkip
        ldx     #ObstacleRow
        lda     b,x
        cmpa    ObstacleProbeRow
        bne     CheckCurrentCarObstaclesSkip

CheckCurrentCarObstacleOil:
        ldb     CurrentCar
        ldx     #CarObstacleCooldown
        tst     b,x
        lbne    CheckCurrentCarObstaclesDone
        lda     #OIL_COOLDOWN_FRAMES
        sta     b,x
        jsr     AdvanceAttractRandom
        ldb     CurrentCar
        ldx     #CarHeading
        lda     b,x
        ldb     AttractRandom
        bitb    #$01
        beq     CheckCurrentCarObstacleOilLeft
        adda    #OIL_HEADING_CHANGE
        bra     CheckCurrentCarObstacleOilStore
CheckCurrentCarObstacleOilLeft:
        suba    #OIL_HEADING_CHANGE
CheckCurrentCarObstacleOilStore:
        anda    #$0F
        ldb     CurrentCar
        sta     b,x
        rts

CheckCurrentCarObstaclesSkip:
        inc     ObstacleProbeIndex
        lda     ObstacleProbeIndex
        cmpa    #OBSTACLE_COUNT
        blo     CheckCurrentCarObstaclesNext
CheckCurrentCarObstaclesDone:
        rts
