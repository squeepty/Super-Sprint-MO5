;==============================================================================
; Randomized persistent oil and water spills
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
        inca
        anda    #OBSTACLE_CANDIDATE_MASK
        sta     ObstacleCandidateIndex
        inc     ObstacleBuildIndex
        lda     ObstacleBuildIndex
        cmpa    #OBSTACLE_COUNT
        blo     InitRaceObstaclesNext

InitRaceObstacleTypes:
        jsr     AdvanceAttractRandom
        lda     AttractRandom
InitRaceObstacleTypeReduce:
        cmpa    #$03
        blo     InitRaceObstacleTypeReady
        suba    #$03
        bra     InitRaceObstacleTypeReduce
InitRaceObstacleTypeReady:
        lsla
        ldx     #ObstacleTypesByCombination
        ldd     a,x
        std     ObstacleType
        rts

; Draw all spill cells after the ordinary track overlays.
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
; spill. Called by static-cell restoration as well as initial drawing.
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

        ldx     #ObstacleType
        tst     b,x
        beq     SelectObstacleCellOil
        lda     SelectedRoadColor
        anda    #$0F
        ora     #COLOR_WATER
        sta     DrawCellColor
        ldu     #CellOil
        bra     SelectObstacleCellFound
SelectObstacleCellOil:
        lda     SelectedRoadColor
        sta     DrawCellColor
        ldu     #CellOil
SelectObstacleCellFound:
        orcc    #$01
        rts

SelectObstacleCellSkip:
        inc     ObstacleProbeIndex
        lda     ObstacleProbeIndex
        cmpa    #OBSTACLE_COUNT
        blo     SelectObstacleCellNext
        andcc   #$FE
        rts

; Apply a spill only when the car centre enters its cell. Oil rotates the
; bearing while preserving speed; water halves speed without changing bearing.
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

CheckCurrentCarObstacle:
        ldb     CurrentCar
        ldx     #CarObstacleCooldown
        tst     b,x
        lbne    CheckCurrentCarObstaclesDone
        lda     #OBSTACLE_COOLDOWN_FRAMES
        sta     b,x
        ldb     ObstacleProbeIndex
        ldx     #ObstacleType
        tst     b,x
        bne     CheckCurrentCarObstacleWater

CheckCurrentCarObstacleOil:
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

CheckCurrentCarObstacleWater:
        ldb     CurrentCar
        ldx     #CarSpeed
        lsr     b,x
        rts

CheckCurrentCarObstaclesSkip:
        inc     ObstacleProbeIndex
        lda     ObstacleProbeIndex
        cmpa    #OBSTACLE_COUNT
        blo     CheckCurrentCarObstaclesNext
CheckCurrentCarObstaclesDone:
        rts
