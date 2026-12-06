;==============================================================================
; Single-screen track, phased car sprites, HUD, and presentation
;==============================================================================

DrawTitleScreen:
        jsr     ClearScreen
        jsr     DrawTitleCheckerBands

        lda     #COLOR_TITLE
        sta     TextColor
        ldu     #TitleText
        lda     #14
        ldb     #5
        jsr     DrawString

        lda     #COLOR_TITLE_VERSION
        sta     DrawCellColor
        ldu     #TitleVersionSprite
        lda     #27
        ldb     #5
        jsr     DrawCellPattern
        lda     #28
        ldb     #5
        jsr     DrawCellPattern

        lda     #COLOR_TEXT
        sta     TextColor
        ldu     #SubtitleText
        lda     #9
        ldb     #8
        jsr     DrawString
        ldu     #TitleFeatureText
        lda     #3
        ldb     #11
        jsr     DrawString
        jsr     DrawControlMode

        lda     #COLOR_TITLE
        sta     TextColor
        ldu     #StartText
        lda     #10
        ldb     #23
        jsr     DrawString
        jmp     InitTitleCars

DrawControlMode:
        lda     #COLOR_TITLE
        sta     TextColor
        ldb     ControlMode
        lslb
        ldx     #ModeNames
        ldu     b,x
        lda     #(TEXT_COLUMNS-26)/2
        ldb     #14
        jsr     DrawString
        lda     #COLOR_PLAYER_ONE
        sta     TextColor
        ldb     ControlMode
        lslb
        ldx     #ModePlayerOneHelp
        ldu     b,x
        lda     #(TEXT_COLUMNS-32)/2
        ldb     #16
        jsr     DrawString
        lda     #COLOR_PLAYER_TWO
        sta     TextColor
        ldb     ControlMode
        lslb
        ldx     #ModePlayerTwoHelp
        ldu     b,x
        lda     #(TEXT_COLUMNS-32)/2
        ldb     #17
        jmp     DrawString

DrawTitleCheckerBands:
        lda     #COLOR_TITLE
        sta     DrawCellColor
        clr     RenderColumn
DrawTitleCheckerNext:
        ldu     #CellChecker
        lda     RenderColumn
        ldb     #2
        jsr     DrawCellPattern
        ldu     #CellChecker
        lda     RenderColumn
        ldb     #21
        jsr     DrawCellPattern
        inc     RenderColumn
        lda     RenderColumn
        cmpa    #TEXT_COLUMNS
        blo     DrawTitleCheckerNext
        rts

; Four westbound racers use both otherwise empty title rows. Erasing the whole
; old field before drawing the new one keeps overtaking cars trail-free.
InitTitleCars:
        clr     CurrentCar
InitTitleCarsNext:
        ldb     CurrentCar
        lslb
        ldx     #TitleCarStartX
        leax    b,x
        ldu     #TitleCarX
        leau    b,u
        ldd     ,x
        std     ,u

        ldb     CurrentCar
        ldx     #TitleCarInitialSpeeds
        lda     b,x
        ldx     #TitleCarSpeed
        sta     b,x
        ldx     #TitleCarTargetSpeed
        sta     b,x
        lda     #TITLE_CAR_SPEED_PERIOD
        ldx     #TitleCarSpeedTimer
        sta     b,x
        ldx     #TitleCarVisible
        clr     b,x

        inc     CurrentCar
        lda     CurrentCar
        cmpa    #CAR_COUNT
        blo     InitTitleCarsNext

        clr     CurrentCar
InitTitleCarsDrawNext:
        jsr     DrawTitleCar
        inc     CurrentCar
        lda     CurrentCar
        cmpa    #CAR_COUNT
        blo     InitTitleCarsDrawNext
        rts

UpdateTitleCars:
        ; Updating all four racers at once overruns the top-of-screen blanking
        ; window: the beam sees cars 0/1 redrawn while cars 2/3 are still
        ; erased. Alternate the two rows so each complete erase/draw handoff
        ; fits before its row is scanned. Cars on the untouched row remain
        ; intact, and same-row overtakes are still erased before either redraw.
        lda     FrameCounter
        anda    #$01
        sta     CurrentCar
        jsr     AdvanceTitleCar
        lda     CurrentCar
        adda    #2
        sta     CurrentCar
        jsr     AdvanceTitleCar

        lda     FrameCounter
        anda    #$01
        sta     CurrentCar
UpdateTitleCarsEraseNext:
        jsr     EraseTitleCar
        lda     CurrentCar
        adda    #2
        sta     CurrentCar
        cmpa    #CAR_COUNT
        blo     UpdateTitleCarsEraseNext

        lda     FrameCounter
        anda    #$01
        sta     CurrentCar
UpdateTitleCarsDrawNext:
        jsr     DrawTitleCar
        lda     CurrentCar
        adda    #2
        sta     CurrentCar
        cmpa    #CAR_COUNT
        blo     UpdateTitleCarsDrawNext
        rts

AdvanceTitleCar:
        ldb     CurrentCar
        ldx     #TitleCarSpeedTimer
        dec     b,x
        bne     AdvanceTitleCarAdjustSpeed
        lda     AttractRandom
        eora    CurrentCar
        anda    #TITLE_CAR_SPEED_VARIATION
        sta     PhysicsDelta
        ldx     #TitleCarInitialSpeeds
        lda     b,x
        adda    PhysicsDelta
        ldx     #TitleCarTargetSpeed
        sta     b,x
        lda     #TITLE_CAR_SPEED_PERIOD
        ldx     #TitleCarSpeedTimer
        sta     b,x

AdvanceTitleCarAdjustSpeed:
        lda     FrameCounter
        adda    CurrentCar
        anda    #$07
        bne     AdvanceTitleCarMove
        ldb     CurrentCar
        ldx     #TitleCarSpeed
        ldy     #TitleCarTargetSpeed
        lda     b,x
        cmpa    b,y
        beq     AdvanceTitleCarMove
        blo     AdvanceTitleCarAccelerate
        dec     b,x
        bra     AdvanceTitleCarMove
AdvanceTitleCarAccelerate:
        inc     b,x

AdvanceTitleCarMove:
        ldb     CurrentCar
        ldx     #TitleCarSpeed
        lda     b,x
        sta     PhysicsDelta
        lslb
        ldu     #TitleCarX
        leau    b,u
        ldd     ,u
        tsta
        bne     AdvanceTitleCarSubtractSpeed
        cmpb    PhysicsDelta
        bls     AdvanceTitleCarWrap
AdvanceTitleCarSubtractSpeed:
        subb    PhysicsDelta
        sbca    #0
        std     ,u
        rts
AdvanceTitleCarWrap:
        ldd     #(TRACK_PIXEL_WIDTH-CAR_SPRITE_WIDTH)*8
        std     ,u
        rts

DrawTitleCar:
        ; Convert this racer's 1/8-pixel position to its saved draw position.
        ldb     CurrentCar
        lslb
        ldx     #TitleCarX
        leax    b,x
        ldu     #TitleCarDrawX
        leau    b,u
        ldd     ,x
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        std     ,u

        lda     1,u
        anda    #$07
        sta     RenderPhase
        ldd     ,u
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        stb     RenderColumn
        jsr     SetTitleCarRenderAddress

        ldy     #CarSpriteMasks+(8*8)
        ldx     RenderAddress
        jsr     SelectBitmapPlane
        lda     #CAR_SPRITE_HEIGHT
        sta     RenderRows
DrawTitleCarBitmap:
        lda     RenderPhase
        sta     PhysicsDelta
        lda     ,y+
        clrb
        tst     PhysicsDelta
        beq     DrawTitleCarShifted
DrawTitleCarShift:
        lsra
        rorb
        dec     PhysicsDelta
        bne     DrawTitleCarShift
DrawTitleCarShifted:
        ora     ,x
        tst     RenderPhase
        beq     DrawTitleCarBitmapLeftOnly
        orb     1,x
        std     ,x
        bra     DrawTitleCarBitmapNext
DrawTitleCarBitmapLeftOnly:
        sta     ,x
DrawTitleCarBitmapNext:
        leax    VIDEO_BYTES_PER_ROW,x
        dec     RenderRows
        bne     DrawTitleCarBitmap

        ldb     CurrentCar
        ldx     #CarColors
        lda     b,x
        sta     RenderColor
        ldx     RenderAddress
        jsr     SelectColorPlane
        lda     #CAR_SPRITE_HEIGHT
        sta     RenderRows
DrawTitleCarColor:
        lda     RenderColor
        sta     ,x
        tst     RenderPhase
        beq     DrawTitleCarColorNext
        sta     1,x
DrawTitleCarColorNext:
        leax    VIDEO_BYTES_PER_ROW,x
        dec     RenderRows
        bne     DrawTitleCarColor
        ldb     CurrentCar
        ldx     #TitleCarVisible
        lda     #1
        sta     b,x
        jmp     SelectBitmapPlane

EraseTitleCar:
        ldb     CurrentCar
        ldx     #TitleCarVisible
        tst     b,x
        beq     EraseTitleCarDone
        lslb
        ldu     #TitleCarDrawX
        leau    b,u
        lda     1,u
        anda    #$07
        sta     RenderPhase
        ldd     ,u
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        stb     RenderColumn
        jsr     SetTitleCarRenderAddress

        ldx     RenderAddress
        jsr     SelectBitmapPlane
        lda     #CAR_SPRITE_HEIGHT
        sta     RenderRows
EraseTitleCarBitmap:
        clr     ,x
        tst     RenderPhase
        beq     EraseTitleCarBitmapNext
        clr     1,x
EraseTitleCarBitmapNext:
        leax    VIDEO_BYTES_PER_ROW,x
        dec     RenderRows
        bne     EraseTitleCarBitmap

        ldx     RenderAddress
        jsr     SelectColorPlane
        lda     #CAR_SPRITE_HEIGHT
        sta     RenderRows
EraseTitleCarColor:
        clr     ,x
        tst     RenderPhase
        beq     EraseTitleCarColorNext
        clr     1,x
EraseTitleCarColorNext:
        leax    VIDEO_BYTES_PER_ROW,x
        dec     RenderRows
        bne     EraseTitleCarColor
        ldb     CurrentCar
        ldx     #TitleCarVisible
        clr     b,x
        jmp     SelectBitmapPlane
EraseTitleCarDone:
        rts

SetTitleCarRenderAddress:
        ldb     CurrentCar
        ldx     #TitleCarRows
        tst     b,x
        beq     SetTitleCarRenderAddressTop
        ldd     #VIDEO_BYTES_PER_ROW*TEXT_CELL_HEIGHT
        bra     SetTitleCarRenderAddressAddColumn
SetTitleCarRenderAddressTop:
        ldd     #VIDEO_BITMAP_BASE
SetTitleCarRenderAddressAddColumn:
        addb    RenderColumn
        adca    #0
        std     RenderAddress
        rts

; Eight exact circuit maps surround the selector. Each 40x22 packed map is
; reduced to an 80x44 two-colour preview, retaining every grass divider.
DrawTrackSelectionScreen:
        jsr     ClearScreen

        lda     #COLOR_TITLE
        sta     TextColor
        ldu     #TrackSelectTitleText
        lda     #12
        clrb
        jsr     DrawString

        clr     MiniTrackIndex
DrawTrackSelectionPreviewNext:
        lda     #COLOR_MINI_TRACK
        ldb     MiniTrackIndex
        cmpb    TrackIndex
        bne     DrawTrackSelectionPreviewColorReady
        lda     #COLOR_MINI_TRACK_SELECTED
DrawTrackSelectionPreviewColorReady:
        sta     MiniTrackColor

        ldb     MiniTrackIndex
        lslb
        ldx     #CircuitTrackPointers
        ldd     b,x
        tfr     d,u
        ldb     MiniTrackIndex
        ldx     #TrackSelectMiniColumns
        lda     b,x
        ldx     #TrackSelectMiniRows
        ldb     b,x
        jsr     DrawTrackSelectionMini

        lda     #COLOR_TEXT
        ldb     MiniTrackIndex
        cmpb    TrackIndex
        bne     DrawTrackSelectionLabelColorReady
        lda     #COLOR_TITLE
DrawTrackSelectionLabelColorReady:
        sta     TextColor
        jsr     DrawTrackSelectionLabel

        inc     MiniTrackIndex
        lda     MiniTrackIndex
        cmpa    #CIRCUIT_COUNT
        blo     DrawTrackSelectionPreviewNext

        jsr     DrawTrackSelectionCurrent

        lda     #COLOR_TEXT
        sta     TextColor
        ldu     #TrackSelectHelpText
        lda     #1
        ldb     #24
        jmp     DrawString

; MiniTrackIndex is the previously selected circuit and TrackIndex is the new
; one. Rotation only changes the two preview/label colours and the small
; current-circuit details; the eight preview bitmaps and static text stay put.
DrawTrackSelectionChange:
        lda     #COLOR_MINI_TRACK
        sta     MiniTrackColor
        jsr     DrawTrackSelectionMiniColor
        lda     #COLOR_TEXT
        sta     TextColor
        jsr     DrawTrackSelectionLabel

        lda     TrackIndex
        sta     MiniTrackIndex
        lda     #COLOR_MINI_TRACK_SELECTED
        sta     MiniTrackColor
        jsr     DrawTrackSelectionMiniColor
        lda     #COLOR_TITLE
        sta     TextColor
        jsr     DrawTrackSelectionLabel

DrawTrackSelectionCurrent:
        lda     #COLOR_TITLE
        sta     TextColor
        ldu     #TrackSelectCurrentBlankText
        lda     #15
        ldb     #10
        jsr     DrawString

        ldb     TrackIndex
        lslb
        ldx     #TrackSelectLabelPointers
        ldd     b,x
        tfr     d,u
        ldb     TrackIndex
        ldx     #TrackSelectCurrentColumns
        lda     b,x
        ldb     #10
        jsr     DrawString

        jsr     FormatSelectedLapRecord
        ldu     #LapRecordText
        lda     #15
        ldb     #11
        jsr     DrawString
        jmp     DrawTrackSelectionCar

DrawTrackSelectionLabel:
        ldb     MiniTrackIndex
        lslb
        ldx     #TrackSelectLabelPointers
        ldd     b,x
        tfr     d,u
        ldb     MiniTrackIndex
        ldx     #TrackSelectLabelColumns
        lda     b,x
        ldx     #TrackSelectLabelRows
        ldb     b,x
        jmp     DrawString

; Input: U = 40x22 packed map, A = screen-byte column, B = text row.
DrawTrackSelectionMini:
        jsr     CellAddress
        stx     MiniTrackDestination
        jsr     SelectBitmapPlane
        lda     #TRACK_HEIGHT_CELLS
        sta     MiniTrackRows
DrawTrackSelectionMiniRow:
        lda     #5
        sta     MiniTrackGroups
DrawTrackSelectionMiniGroup:
        lda     ,u
        lsra
        lsra
        lsra
        lsra
        jsr     ExpandMiniNibble
        sta     ,x
        sta     VIDEO_BYTES_PER_ROW,x
        leax    1,x
        lda     ,u+
        anda    #$0F
        jsr     ExpandMiniNibble
        sta     ,x
        sta     VIDEO_BYTES_PER_ROW,x
        leax    1,x
        dec     MiniTrackGroups
        bne     DrawTrackSelectionMiniGroup
        leax    70,x
        dec     MiniTrackRows
        bne     DrawTrackSelectionMiniRow

        bra     DrawTrackSelectionMiniColorAtDestination

; Recolour only the 10x44-byte preview selected by MiniTrackIndex.
DrawTrackSelectionMiniColor:
        ldb     MiniTrackIndex
        ldx     #TrackSelectMiniColumns
        lda     b,x
        ldx     #TrackSelectMiniRows
        ldb     b,x
        jsr     CellAddress
        stx     MiniTrackDestination
DrawTrackSelectionMiniColorAtDestination:
        jsr     SelectColorPlane
        ldx     MiniTrackDestination
        lda     #TRACK_HEIGHT_CELLS*2
        sta     MiniTrackRows
DrawTrackSelectionMiniColorRow:
        ldb     #10
        lda     MiniTrackColor
DrawTrackSelectionMiniColorByte:
        sta     ,x+
        decb
        bne     DrawTrackSelectionMiniColorByte
        leax    VIDEO_BYTES_PER_ROW-10,x
        dec     MiniTrackRows
        bne     DrawTrackSelectionMiniColorRow
        jmp     SelectBitmapPlane

ExpandMiniNibble:
        ldy     #DoubleBitNibbles
        lda     a,y
        rts

; A doubled 16x16 version of the selected car points toward its circuit.
DrawTrackSelectionCar:
        ldb     TrackIndex
        ldx     #TrackSelectHeadings
        lda     b,x
        ldb     #8
        mul
        ldu     #CarSpriteMasks
        leau    d,u

        lda     #19
        ldb     #12
        jsr     CellAddress
        stx     MiniTrackDestination
        jsr     SelectBitmapPlane
        lda     #8
        sta     MiniTrackRows
DrawTrackSelectionCarRow:
        lda     ,u+
        sta     MiniTrackBits
        lsra
        lsra
        lsra
        lsra
        tfr     a,b
        ldy     #DoubleBitNibbles
        lda     b,y
        sta     ,x
        sta     VIDEO_BYTES_PER_ROW,x
        lda     MiniTrackBits
        anda    #$0F
        tfr     a,b
        lda     b,y
        sta     1,x
        sta     VIDEO_BYTES_PER_ROW+1,x
        leax    VIDEO_BYTES_PER_ROW*2,x
        dec     MiniTrackRows
        bne     DrawTrackSelectionCarRow

        jsr     SelectColorPlane
        ldx     MiniTrackDestination
        ldb     #16
DrawTrackSelectionCarColor:
        lda     #COLOR_PLAYER_ONE
        sta     ,x
        sta     1,x
        leax    VIDEO_BYTES_PER_ROW,x
        decb
        bne     DrawTrackSelectionCarColor
        jmp     SelectBitmapPlane

DrawRaceScreen:
DrawRaceScaffold:
        jsr     ClearScreen
        jsr     DrawTrack
        jsr     DrawFinishLine
        jsr     DrawTrackDetails
        jsr     DrawRaceHudInitial
        ldu     #StatusReadyText
        jsr     DrawRaceStatus
        jsr     DrawCars
        tst     AttractMode
        bne     DrawRaceScaffoldDone
        ldu     #StatusThreeText
        jsr     DrawRaceStatus
        lda     #START_SIGNAL_RED_MASK+START_SIGNAL_YELLOW_MASK+START_SIGNAL_GREEN_MASK
        jmp     DrawRaceStartSignal
DrawRaceScaffoldDone:
        rts

; Draw all 40x22 authored tiles. Road edge art is generated from the collision
; map so no visual curb can disagree with the physical barrier.
DrawTrack:
        ldx     #ActiveTrackMap
        stx     RenderMapPointer
        clr     RenderRow
DrawTrackRow:
        clr     RenderColumn
DrawTrackColumn:
        ldx     RenderMapPointer
        tst     ,x
        bne     DrawTrackRoad

        jsr     SelectGrassPattern
        bra     DrawTrackCell

DrawTrackRoad:
        jsr     BuildRoadTile
        lda     RenderColor
        sta     DrawCellColor
        ldu     #TrackTileScratch

DrawTrackCell:
        lda     RenderColumn
        ldb     RenderRow
        addb    #TRACK_SCREEN_ROW
        jsr     DrawCellPattern
        ldx     RenderMapPointer
        leax    1,x
        stx     RenderMapPointer
        inc     RenderColumn
        lda     RenderColumn
        cmpa    #TRACK_WIDTH_CELLS
        blo     DrawTrackColumn
        inc     RenderRow
        lda     RenderRow
        cmpa    #TRACK_HEIGHT_CELLS
        blo     DrawTrackRow
        rts

BuildRoadTile:
        ldx     #TrackTileScratch
        ldd     #$0000
        std     ,x++
        std     ,x++
        std     ,x++
        std     ,x++
        lda     SelectedRoadColor
        sta     RenderColor

        ; Top neighbour.
        tst     RenderRow
        beq     BuildRoadTileTopCurb
        ldx     RenderMapPointer
        tst     -TRACK_WIDTH_CELLS,x
        bne     BuildRoadTileBottom
BuildRoadTileTopCurb:
        ldu     #CurbTop
        jsr     OrTrackTilePattern

BuildRoadTileBottom:
        lda     RenderRow
        cmpa    #TRACK_HEIGHT_CELLS-1
        beq     BuildRoadTileBottomCurb
        ldx     RenderMapPointer
        tst     TRACK_WIDTH_CELLS,x
        bne     BuildRoadTileLeft
BuildRoadTileBottomCurb:
        ldu     #CurbBottom
        jsr     OrTrackTilePattern

BuildRoadTileLeft:
        tst     RenderColumn
        beq     BuildRoadTileLeftCurb
        ldx     RenderMapPointer
        tst     -1,x
        bne     BuildRoadTileRight
BuildRoadTileLeftCurb:
        ldu     #CurbLeft
        jsr     OrTrackTilePattern

BuildRoadTileRight:
        lda     RenderColumn
        cmpa    #TRACK_WIDTH_CELLS-1
        beq     BuildRoadTileRightCurb
        ldx     RenderMapPointer
        tst     1,x
        bne     BuildRoadTileDone
BuildRoadTileRightCurb:
        ldu     #CurbRight
        jsr     OrTrackTilePattern
BuildRoadTileDone:
        rts

OrTrackTilePattern:
        lda     SelectedCurbColor
        sta     RenderColor
        ldx     #TrackTileScratch
        ldb     #8
OrTrackTilePatternNext:
        lda     ,u+
        ora     ,x
        sta     ,x+
        decb
        bne     OrTrackTilePatternNext
        rts

DrawFinishLine:
        lda     SelectedLineColor
        sta     DrawCellColor
        ldb     TrackIndex
        ldx     #CircuitFinishTopRow
        lda     b,x
        sta     RenderRow
        ldx     #CircuitFinishBottomRow
        lda     b,x
        sta     FootprintBottom
DrawFinishLineNext:
        ldu     #CellFinish
        ldb     TrackIndex
        ldx     #CircuitFinishColumn
        lda     b,x
        ldb     RenderRow
        addb    #TRACK_SCREEN_ROW
        jsr     DrawCellPattern
        inc     RenderRow
        lda     RenderRow
        cmpa    FootprintBottom
        blo     DrawFinishLineNext
        rts

DrawTrackDetails:
        lda     SelectedLineColor
        sta     DrawCellColor
        ldb     TrackIndex
        ldx     #CircuitArrow1Column
        lda     b,x
        sta     RenderColumn
        ldx     #CircuitArrow1Row
        lda     b,x
        sta     RenderRow
        ldx     #CircuitArrow1Direction
        lda     b,x
        beq     DrawTrackDetailsArrow1Right
        ldu     #CellArrowLeft
        bra     DrawTrackDetailsArrow1Ready
DrawTrackDetailsArrow1Right:
        ldu     #CellArrowRight
DrawTrackDetailsArrow1Ready:
        lda     RenderColumn
        ldb     RenderRow
        addb    #TRACK_SCREEN_ROW
        jsr     DrawCellPattern

        ldb     TrackIndex
        ldx     #CircuitArrow2Column
        lda     b,x
        sta     RenderColumn
        ldx     #CircuitArrow2Row
        lda     b,x
        sta     RenderRow
        ldx     #CircuitArrow2Direction
        lda     b,x
        beq     DrawTrackDetailsArrow2Right
        ldu     #CellArrowLeft
        bra     DrawTrackDetailsArrow2Ready
DrawTrackDetailsArrow2Right:
        ldu     #CellArrowRight
DrawTrackDetailsArrow2Ready:
        lda     RenderColumn
        ldb     RenderRow
        addb    #TRACK_SCREEN_ROW
        jsr     DrawCellPattern
        jsr     DrawTrackFeatureDetails
        jmp     DrawRaceObstacles

; Repaint the authored elevation silhouettes after the base road. These cells
; are also selected by DrawStaticTrackCell when a moving sprite is erased.
DrawTrackFeatureDetails:
        lda     TrackIndex
        cmpa    #CIRCUIT_VERTICAL_RAMP_INDEX
        beq     DrawVerticalRampDetails
        cmpa    #CIRCUIT_RAMP_INDEX
        beq     DrawRampDetails
        rts

DrawVerticalRampDetails:
        lda     #18
        sta     RenderColumn
DrawVerticalRampDetailsNext:
        lda     RenderColumn
        ldb     #8
        jsr     DrawStaticTrackCell
        lda     RenderColumn
        ldb     #13
        jsr     DrawStaticTrackCell
        inc     RenderColumn
        lda     RenderColumn
        cmpa    #22
        blo     DrawVerticalRampDetailsNext
        rts

DrawRampDetails:
        lda     #8
        sta     RenderRow
DrawRampDetailsNext:
        lda     #21
        ldb     RenderRow
        jsr     DrawStaticTrackCell
        lda     #24
        ldb     RenderRow
        jsr     DrawStaticTrackCell
        inc     RenderRow
        lda     RenderRow
        cmpa    #11
        blo     DrawRampDetailsNext
        rts

RefreshRaceHudValues:
        lda     RacePosition
        adda    #'0'
        sta     RaceHudText+17
        lda     HumanCount
        cmpa    #2
        bne     RefreshHudSpeed
        lda     RacePosition+1
        bra     RefreshHudSecondValue
RefreshHudSpeed:
        lda     CarSpeed
        lsra
        lsra
        lsra
RefreshHudSecondValue:
        adda    #'0'
        sta     RaceHudText+25

        ; Convert the 0-90 second clock to two decimal glyphs. This runs only
        ; during HUD refreshes, avoiding general division on the 1 MHz CPU.
        lda     RaceTimeSeconds
        ldb     #'0'
RefreshRaceHudTimeTens:
        cmpa    #10
        blo     RefreshRaceHudTimeOnes
        suba    #10
        incb
        bra     RefreshRaceHudTimeTens
RefreshRaceHudTimeOnes:
        stb     RaceHudText+37
        adda    #'0'
        sta     RaceHudText+38

        lda     CarLap
        jsr     FormatRaceLapGlyph
        sta     RaceFieldText+15
        lda     CarLap+1
        jsr     FormatRaceLapGlyph
        sta     RaceFieldText+18
        lda     CarLap+2
        jsr     FormatRaceLapGlyph
        sta     RaceFieldText+21
        lda     CarLap+3
        jsr     FormatRaceLapGlyph
        sta     RaceFieldText+24
        rts

; Runtime counters hold completed laps. Present the active lap as 1-3 and keep
; a finished car at 3 instead of allowing a fourth display value.
FormatRaceLapGlyph:
        cmpa    #RACE_LAPS
        bhs     FormatRaceLapGlyphReady
        inca
FormatRaceLapGlyphReady:
        adda    #'0'
        rts

DrawRaceHudInitial:
        ldx     #SoloHudLabels
        lda     HumanCount
        cmpa    #2
        bne     DrawHudLabels
        ldx     #TwoPlayerHudLabels
DrawHudLabels:
        ldu     #RaceHudText+13
        ldb     #13
DrawHudLabelNext:
        lda     ,x+
        sta     ,u+
        decb
        bne     DrawHudLabelNext
        jsr     RefreshRaceHudValues
        ldu     #RaceHudText
        ldx     #VIDEO_BITMAP_BASE
DrawHudTopNext:
        lda     ,u+
        beq     DrawHudField
        pshs    u
        jsr     DrawHudTopGlyph
        puls    u
        leax    1,x
        bra     DrawHudTopNext
DrawHudField:
        lda     #COLOR_TEXT
        sta     TextColor
        ldu     #RaceFieldText
        clra
        ldb     #1
        jsr     DrawString
        jmp     DrawRaceHudCars

; A is the glyph and X is its address on the first scanline of the HUD.
; Both the initial row and live position updates use the car sprite palette.
DrawHudTopGlyph:
        ldb     HumanCount
        cmpb    #2
        bne     DrawHudNeutralGlyph
        cmpx    #VIDEO_BITMAP_BASE+13
        blo     DrawHudNeutralGlyph
        cmpx    #VIDEO_BITMAP_BASE+18
        blo     DrawHudP1Glyph
        cmpx    #VIDEO_BITMAP_BASE+21
        blo     DrawHudNeutralGlyph
        cmpx    #VIDEO_BITMAP_BASE+26
        bhs     DrawHudNeutralGlyph
        ldb     CarColors+1
        bra     DrawHudColoredGlyph
DrawHudP1Glyph:
        ldb     CarColors
        bra     DrawHudColoredGlyph
DrawHudNeutralGlyph:
        ldb     #COLOR_TEXT
DrawHudColoredGlyph:
        stb     TextColor
        jmp     DrawGlyphAtX

; Use the same Formula-style mask and per-car colours as the racers on the
; track, replacing the old Y/R/B/G text keys on the second HUD row.
DrawRaceHudCars:
        clr     CurrentCar
DrawRaceHudCarsNext:
        ldb     CurrentCar
        ldx     #CarColors
        lda     b,x
        sta     DrawCellColor

        lda     CurrentCar
        ldb     #3
        mul
        addb    #14
        tfr     b,a
        ldb     #1
        ldu     #CarSpriteMasks
        jsr     DrawCellPattern

        inc     CurrentCar
        lda     CurrentCar
        cmpa    #CAR_COUNT
        blo     DrawRaceHudCarsNext
        rts

; Redraw position, speed, and laps at the low-cost eight-update cadence. Time
; has its own exact second-boundary path below.
UpdateRaceHud:
        jsr     RefreshRaceHudValues

        lda     #17
        clrb
        jsr     CellAddress
        lda     RaceHudText+17
        jsr     DrawHudTopGlyph
        lda     #25
        clrb
        jsr     CellAddress
        lda     RaceHudText+25
        jsr     DrawHudTopGlyph

        lda     #COLOR_TEXT
        sta     TextColor
        lda     #15
        ldb     #1
        jsr     CellAddress
        lda     RaceFieldText+15
        jsr     DrawGlyphAtX
        lda     #18
        ldb     #1
        jsr     CellAddress
        lda     RaceFieldText+18
        jsr     DrawGlyphAtX
        lda     #21
        ldb     #1
        jsr     CellAddress
        lda     RaceFieldText+21
        jsr     DrawGlyphAtX
        lda     #24
        ldb     #1
        jsr     CellAddress
        lda     RaceFieldText+24
        jmp     DrawGlyphAtX

; Redraw both countdown digits in the same update that changes the stored
; second, eliminating the former 24/32-update visual quantization.
UpdateRaceHudTime:
        jsr     RefreshRaceHudValues
        lda     #COLOR_TEXT
        sta     TextColor
        lda     #37
        clrb
        jsr     CellAddress
        lda     RaceHudText+37
        jsr     DrawGlyphAtX
        leax    1,x
        lda     RaceHudText+38
        jmp     DrawGlyphAtX

; Draw a centred 80x32 black gantry with four rounded-corner sprites, then paint
; three 16x16 lamps. A set bit in A lights a lamp; clear bits leave it dim grey.
DrawRaceStartSignal:
        sta     RaceStartSignalState
        lda     #1
        sta     RaceStartSignalVisible

        lda     #COLOR_BACKGROUND
        sta     DrawCellColor
        lda     #START_SIGNAL_TOP_ROW
        sta     RenderRow
DrawRaceStartSignalPanelRow:
        lda     RenderRow
        cmpa    #START_SIGNAL_TOP_ROW
        beq     DrawRaceStartSignalPanelInset
        cmpa    #START_SIGNAL_TOP_ROW+START_SIGNAL_HEIGHT-1
        beq     DrawRaceStartSignalPanelInset
        lda     #START_SIGNAL_LEFT_COLUMN
        sta     RenderColumn
        lda     #START_SIGNAL_LEFT_COLUMN+START_SIGNAL_WIDTH
        sta     FootprintRight
        bra     DrawRaceStartSignalPanelColumn
DrawRaceStartSignalPanelInset:
        lda     #START_SIGNAL_LEFT_COLUMN+1
        sta     RenderColumn
        lda     #START_SIGNAL_LEFT_COLUMN+START_SIGNAL_WIDTH-1
        sta     FootprintRight
DrawRaceStartSignalPanelColumn:
        ldu     #CellBlank
        lda     RenderColumn
        ldb     RenderRow
        jsr     DrawCellPattern
        inc     RenderColumn
        lda     RenderColumn
        cmpa    FootprintRight
        blo     DrawRaceStartSignalPanelColumn
        inc     RenderRow
        lda     RenderRow
        cmpa    #START_SIGNAL_TOP_ROW+START_SIGNAL_HEIGHT
        blo     DrawRaceStartSignalPanelRow

        jsr     DrawRaceStartSignalCorners

        lda     #COLOR_START_LIGHT_OFF
        ldb     RaceStartSignalState
        bitb    #START_SIGNAL_RED_MASK
        beq     DrawRaceStartSignalRedReady
        lda     #COLOR_START_RED
DrawRaceStartSignalRedReady:
        sta     DrawCellColor
        lda     #START_SIGNAL_RED_COLUMN
        jsr     DrawRaceStartLight

        lda     #COLOR_START_LIGHT_OFF
        ldb     RaceStartSignalState
        bitb    #START_SIGNAL_YELLOW_MASK
        beq     DrawRaceStartSignalYellowReady
        lda     #COLOR_START_YELLOW
DrawRaceStartSignalYellowReady:
        sta     DrawCellColor
        lda     #START_SIGNAL_YELLOW_COLUMN
        jsr     DrawRaceStartLight

        lda     #COLOR_START_LIGHT_OFF
        ldb     RaceStartSignalState
        bitb    #START_SIGNAL_GREEN_MASK
        beq     DrawRaceStartSignalGreenReady
        lda     #COLOR_START_GREEN
DrawRaceStartSignalGreenReady:
        sta     DrawCellColor
        lda     #START_SIGNAL_GREEN_COLUMN
        jmp     DrawRaceStartLight

DrawRaceStartSignalCorners:
        ldu     #StartSignalCornerTopLeftSprite
        lda     #START_SIGNAL_LEFT_COLUMN
        ldb     #START_SIGNAL_TOP_ROW
        jsr     DrawRaceStartCornerSprite
        ldu     #StartSignalCornerTopRightSprite
        lda     #START_SIGNAL_LEFT_COLUMN+START_SIGNAL_WIDTH-1
        ldb     #START_SIGNAL_TOP_ROW
        jsr     DrawRaceStartCornerSprite
        ldu     #StartSignalCornerBottomLeftSprite
        lda     #START_SIGNAL_LEFT_COLUMN
        ldb     #START_SIGNAL_TOP_ROW+START_SIGNAL_HEIGHT-1
        jsr     DrawRaceStartCornerSprite
        ldu     #StartSignalCornerBottomRightSprite
        lda     #START_SIGNAL_LEFT_COLUMN+START_SIGNAL_WIDTH-1
        ldb     #START_SIGNAL_TOP_ROW+START_SIGNAL_HEIGHT-1
        jmp     DrawRaceStartCornerSprite

; Input U = corner mask, A/B = screen cell. Mask bits are black housing pixels;
; clear bits reveal the road or grass colour beneath the rounded edge.
DrawRaceStartCornerSprite:
        sta     FootprintLeft
        stb     FootprintTop
        subb    #TRACK_SCREEN_ROW
        lda     FootprintLeft
        sta     RenderColumn
        tfr     b,a
        ldb     #TRACK_WIDTH_CELLS
        mul
        addb    RenderColumn
        adca    #0
        ldx     #ActiveTrackMap
        leax    d,x
        lda     SelectedGrassColor
        tst     ,x
        beq     DrawRaceStartCornerColorReady
        lda     SelectedRoadColor
DrawRaceStartCornerColorReady:
        anda    #$0F                    ; keep the surface background, use black for the housing
        sta     DrawCellColor
        lda     FootprintLeft
        ldb     FootprintTop
        jmp     DrawCellPattern

; Input A = left text column. DrawCellColor selects the active or dim colour.
DrawRaceStartLight:
        sta     RenderColumn
        ldu     #CellStartLightTopLeft
        ldb     #START_SIGNAL_TOP_ROW+1
        jsr     DrawCellPattern
        ldu     #CellStartLightTopRight
        lda     RenderColumn
        inca
        ldb     #START_SIGNAL_TOP_ROW+1
        jsr     DrawCellPattern
        ldu     #CellStartLightBottomLeft
        lda     RenderColumn
        ldb     #START_SIGNAL_TOP_ROW+2
        jsr     DrawCellPattern
        ldu     #CellStartLightBottomRight
        lda     RenderColumn
        inca
        ldb     #START_SIGNAL_TOP_ROW+2
        jmp     DrawCellPattern

; Input A = left text column. Update only the foreground attributes covering
; one 16x16 lamp. The circle bitmap and every other part of the gantry remain
; untouched, avoiding the large visible repaint at each countdown transition.
UpdateRaceStartLightColor:
        sta     RenderColumn
        ldb     #START_SIGNAL_TOP_ROW+1
        jsr     CellAddress
        jsr     SelectColorPlane
        lda     #TEXT_CELL_HEIGHT*2
        sta     RenderRows
UpdateRaceStartLightColorRow:
        lda     ,x
        anda    #$0F
        ora     DrawCellColor
        sta     ,x
        lda     1,x
        anda    #$0F
        ora     DrawCellColor
        sta     1,x
        leax    VIDEO_BYTES_PER_ROW,x
        dec     RenderRows
        bne     UpdateRaceStartLightColorRow
        jmp     SelectBitmapPlane

; Restore every covered track cell. This runs before the next moving-car draw,
; so the disappearing overlay cannot punch holes through a racer.
EraseRaceStartSignal:
        tst     RaceStartSignalVisible
        beq     EraseRaceStartSignalDone
        clr     RaceStartSignalVisible
        lda     #START_SIGNAL_TRACK_TOP
        sta     FootprintTop
EraseRaceStartSignalRow:
        lda     #START_SIGNAL_LEFT_COLUMN
        sta     FootprintLeft
EraseRaceStartSignalColumn:
        lda     FootprintLeft
        ldb     FootprintTop
        jsr     DrawStaticTrackCell
        inc     FootprintLeft
        lda     FootprintLeft
        cmpa    #START_SIGNAL_LEFT_COLUMN+START_SIGNAL_WIDTH
        blo     EraseRaceStartSignalColumn
        inc     FootprintTop
        lda     FootprintTop
        cmpa    #START_SIGNAL_TRACK_TOP+START_SIGNAL_HEIGHT
        blo     EraseRaceStartSignalRow
EraseRaceStartSignalDone:
        rts

; Input U = a padded 40-character status line.
DrawRaceStatus:
        lda     #COLOR_TEXT
        sta     TextColor
        clra
        ldb     #24
        jmp     DrawString

; Clear the status row, then center the selected circuit's existing name.
; Warnings temporarily replace it and call this again when their timer ends.
DrawRaceTrackNameStatus:
        ldu     #StatusRaceBlankText
        jsr     DrawRaceStatus
        lda     #COLOR_TEXT
        sta     TextColor
        ldb     TrackIndex
        lslb
        ldx     #TrackSelectLabelPointers
        ldu     b,x
        ldb     TrackIndex
        ldx     #TrackSelectCurrentColumns
        lda     b,x
        ldb     #24
        jmp     DrawString

DrawRaceWarning:
        ldu     #StatusWrongDirectionText
        lda     HumanCount
        cmpa    #2
        bne     DrawRaceWarningColor
        ldb     WarningDrivers
        lslb
        ldx     #MultiplayerWarningTexts
        ldu     b,x
DrawRaceWarningColor:
        lda     #COLOR_WARNING
        ldb     FrameCounter
        bitb    #$08
        beq     DrawRaceWarningColorReady
        lda     #COLOR_WARNING_DIM
DrawRaceWarningColorReady:
        sta     TextColor
        clra
        ldb     #24
        jmp     DrawString

DrawResultsStatus:
        lda     HumanCount
        cmpa    #2
        bne     DrawSoloResults
        lda     RacePosition
        adda    #'0'
        sta     TwoPlayerResults+7
        lda     RacePosition+1
        adda    #'0'
        sta     TwoPlayerResults+16
        ldu     #TwoPlayerResults
        bra     DrawResultsLine
DrawSoloResults:
        lda     RacePosition
        adda    #'0'
        sta     StatusResultsText+14
        ldu     #StatusResultsText
DrawResultsLine:
        jsr     DrawRaceStatus
        jsr     FormatSelectedLapRecord
        ldu     #LapRecordText
        lda     #18
        ldb     #24
        jmp     DrawString

; Convert the selected circuit's 25 Hz best-lap ticks to BEST SS:HH. The
; 90-second race limit guarantees a two-digit seconds field.
FormatSelectedLapRecord:
        ldb     TrackIndex
        lslb
        ldx     #CircuitLapRecords
        ldd     b,x
        beq     FormatSelectedLapRecordNone
        std     RenderAddress
        lda     #'0'
        sta     LapRecordText+5
FormatSelectedLapRecordTens:
        ldd     RenderAddress
        cmpd    #RACE_UPDATES_PER_SECOND*10
        blo     FormatSelectedLapRecordOnesInit
        subd    #RACE_UPDATES_PER_SECOND*10
        std     RenderAddress
        inc     LapRecordText+5
        bra     FormatSelectedLapRecordTens
FormatSelectedLapRecordOnesInit:
        lda     #'0'
        sta     LapRecordText+6
FormatSelectedLapRecordOnes:
        ldd     RenderAddress
        cmpd    #RACE_UPDATES_PER_SECOND
        blo     FormatSelectedLapRecordHundredths
        subd    #RACE_UPDATES_PER_SECOND
        std     RenderAddress
        inc     LapRecordText+6
        bra     FormatSelectedLapRecordOnes
FormatSelectedLapRecordHundredths:
        lda     RenderAddress+1
        ldb     #4
        mul
        stb     RenderRows
        lda     #'0'
        sta     LapRecordText+8
FormatSelectedLapRecordHundredthsTens:
        lda     RenderRows
        cmpa    #10
        blo     FormatSelectedLapRecordHundredthsOnes
        suba    #10
        sta     RenderRows
        inc     LapRecordText+8
        bra     FormatSelectedLapRecordHundredthsTens
FormatSelectedLapRecordHundredthsOnes:
        adda    #'0'
        sta     LapRecordText+9
        rts
FormatSelectedLapRecordNone:
        lda     #'-'
        sta     LapRecordText+5
        sta     LapRecordText+6
        sta     LapRecordText+8
        sta     LapRecordText+9
        rts

;------------------------------------------------------------------------------
; Moving car restoration and drawing
;------------------------------------------------------------------------------

EraseCars:
        tst     CarsDrawn
        beq     EraseCarsDone
        ; Match draw priority (drones 1-3, then player 0).  With all static
        ; footprints restored before any new sprite is drawn, this order
        ; minimizes the longest per-car blank interval, especially for the
        ; player car which is deliberately redrawn last.
        lda     #1
        sta     CurrentCar
EraseCarsDroneNext:
        jsr     RestoreCurrentCarFootprint
        inc     CurrentCar
        lda     CurrentCar
        cmpa    #CAR_COUNT
        blo     EraseCarsDroneNext
        clr     CurrentCar
        jsr     RestoreCurrentCarFootprint
        clr     CurrentCar
EraseHelicoptersNext:
        jsr     RestoreCurrentHelicopterFootprint
        inc     CurrentCar
        lda     CurrentCar
        cmpa    #CAR_COUNT
        blo     EraseHelicoptersNext
        clr     CarsDrawn
EraseCarsDone:
        rts

RestoreCurrentCarFootprint:
        ; Leave an unchanged, normal stationary car on screen. Erasing and
        ; redrawing the same pixels creates a visible blank interval on the
        ; single-buffered display. Moving, turning, airborne, and recovering
        ; cars still take the complete restore/draw path.
        ldb     CurrentCar
        ldx     #CarSpeed
        tst     b,x
        bne     RestoreCurrentCarFootprintLoad
        ldx     #CarCrashState
        tst     b,x
        bne     RestoreCurrentCarFootprintLoad
        ldx     #CarAirTimer
        tst     b,x
        bne     RestoreCurrentCarFootprintLoad
        ldx     #CarHeading
        lda     b,x
        ldx     #CarDrawHeading
        cmpa    b,x
        bne     RestoreCurrentCarFootprintLoad
        jsr     GetCurrentCarPixel
        ldb     CurrentCar
        lslb
        ldx     #CarDrawX
        ldd     b,x
        cmpd    PhysicsPixelX
        bne     RestoreCurrentCarFootprintLoad
        ldb     CurrentCar
        ldx     #CarDrawY
        lda     b,x
        cmpa    PhysicsPixelY
        beq     RestoreCurrentCarDone

RestoreCurrentCarFootprintLoad:
        ; Recover the old integer position saved by DrawCurrentCar.
        ldb     CurrentCar
        lslb
        ldx     #CarDrawX
        ldd     b,x
        std     PhysicsPixelX
        ldb     CurrentCar
        ldx     #CarDrawY
        lda     b,x
        sta     PhysicsPixelY

RestoreMovingFootprint:
        ldd     PhysicsPixelX
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        stb     FootprintLeft
        stb     FootprintRight
        lda     PhysicsPixelX+1
        anda    #$07
        beq     RestoreCurrentCarHorizontalReady
        inc     FootprintRight
RestoreCurrentCarHorizontalReady:
        lda     PhysicsPixelY
        lsra
        lsra
        lsra
        sta     FootprintTop
        sta     FootprintBottom
        lda     PhysicsPixelY
        anda    #$07
        beq     RestoreCurrentCarVerticalReady
        inc     FootprintBottom
RestoreCurrentCarVerticalReady:
        lda     FootprintLeft
        ldb     FootprintTop
        jsr     DrawStaticTrackCell
        lda     FootprintRight
        cmpa    FootprintLeft
        beq     RestoreCurrentCarBottom
        ldb     FootprintTop
        jsr     DrawStaticTrackCell
RestoreCurrentCarBottom:
        lda     FootprintBottom
        cmpa    FootprintTop
        beq     RestoreMovingFootprintDone
        lda     FootprintLeft
        ldb     FootprintBottom
        jsr     DrawStaticTrackCell
        lda     FootprintRight
        cmpa    FootprintLeft
        beq     RestoreMovingFootprintDone
        ldb     FootprintBottom
        jsr     DrawStaticTrackCell
RestoreMovingFootprintDone:
RestoreCurrentCarDone:
        rts

RestoreCurrentHelicopterFootprint:
        ldb     CurrentCar
        ldx     #HelicopterDrawn
        tst     b,x
        beq     RestoreCurrentHelicopterDone
        clr     b,x

        ldb     CurrentCar
        lslb
        ldx     #HelicopterDrawX
        ldd     b,x
        std     PhysicsPixelX
        ldb     CurrentCar
        ldx     #HelicopterDrawY
        lda     b,x
        sta     PhysicsPixelY
        lbra    RestoreMovingFootprint
RestoreCurrentHelicopterDone:
        rts

; Input A/B = track-local cell column/row. Redraws road, grass, and the static
; overlays a moving car can touch.
DrawStaticTrackCell:
        cmpa    #TRACK_WIDTH_CELLS
        lbhs    DrawStaticTrackCellDone
        cmpb    #TRACK_HEIGHT_CELLS
        lbhs    DrawStaticTrackCellDone
        sta     RenderColumn
        stb     RenderRow
        lda     RenderRow
        ldb     #TRACK_WIDTH_CELLS
        mul
        addb    RenderColumn
        adca    #0
        ldx     #ActiveTrackMap
        leax    d,x
        stx     RenderMapPointer
        tst     ,x
        lbeq    DrawStaticTrackGrass

        jsr     SelectTrackFeatureCell
        lbcs    DrawStaticTrackPattern
        jsr     SelectObstacleCell
        lbcs    DrawStaticTrackPattern

        ldb     TrackIndex
        ldx     #CircuitFinishColumn
        lda     b,x
        cmpa    RenderColumn
        bne     DrawStaticTrackArrow1
        lda     RenderRow
        ldb     TrackIndex
        ldx     #CircuitFinishTopRow
        cmpa    b,x
        blo     DrawStaticTrackArrow1
        ldx     #CircuitFinishBottomRow
        cmpa    b,x
        bhs     DrawStaticTrackArrow1
DrawStaticTrackFinish:
        lda     SelectedLineColor
        sta     DrawCellColor
        ldu     #CellFinish
        bra     DrawStaticTrackPattern

DrawStaticTrackArrow1:
        ldb     TrackIndex
        ldx     #CircuitArrow1Column
        lda     b,x
        cmpa    RenderColumn
        bne     DrawStaticTrackArrow2
        ldx     #CircuitArrow1Row
        lda     b,x
        cmpa    RenderRow
        bne     DrawStaticTrackArrow2
        ldx     #CircuitArrow1Direction
        lda     b,x
        beq     DrawStaticTrackRightArrow
        ldu     #CellArrowLeft
        bra     DrawStaticTrackArrowPattern
DrawStaticTrackRightArrow:
        ldu     #CellArrowRight
DrawStaticTrackArrowPattern:
        lda     SelectedLineColor
        sta     DrawCellColor
        bra     DrawStaticTrackPattern

DrawStaticTrackArrow2:
        ldb     TrackIndex
        ldx     #CircuitArrow2Column
        lda     b,x
        cmpa    RenderColumn
        bne     DrawStaticTrackRoad
        ldx     #CircuitArrow2Row
        lda     b,x
        cmpa    RenderRow
        bne     DrawStaticTrackRoad
        ldx     #CircuitArrow2Direction
        lda     b,x
        beq     DrawStaticTrackRightArrow
        ldu     #CellArrowLeft
        bra     DrawStaticTrackArrowPattern

DrawStaticTrackRoad:
        jsr     BuildRoadTile
        lda     RenderColor
        sta     DrawCellColor
        ldu     #TrackTileScratch
        bra     DrawStaticTrackPattern
DrawStaticTrackGrass:
        jsr     SelectGrassPattern
DrawStaticTrackPattern:
        lda     RenderColumn
        ldb     RenderRow
        addb    #TRACK_SCREEN_ROW
        jmp     DrawCellPattern
DrawStaticTrackCellDone:
        rts

; Select one of four sparse mid-tone patterns without changing the authored map.
; Static-cell restoration calls the same selector, so car/effect footprints
; recover the exact texture that was present before the moving object.
SelectGrassPattern:
        lda     SelectedGrassColor
        sta     DrawCellColor
        lda     RenderRow
        lsla
        eora    RenderRow
        eora    RenderColumn
        anda    #$03
        lsla
        ldx     #GrassPatternPointers
        ldu     a,x
        rts

;------------------------------------------------------------------------------
; Short-lived skid and dust feedback
;------------------------------------------------------------------------------

; Run after old car footprints are restored and before the new cars are drawn.
; Expired overlays restore complete static cells first; active overlays are
; then redrawn so a passing car cannot permanently erase them.
UpdateSurfaceFeedback:
        clr     CurrentCar
UpdateSurfaceFeedbackTickNext:
        ldb     CurrentCar
        ldx     #SurfaceFeedbackTimer
        tst     b,x
        beq     UpdateSurfaceFeedbackTickSkip
        dec     b,x
        bne     UpdateSurfaceFeedbackTickSkip
        jsr     RestoreSurfaceFeedbackSlot
UpdateSurfaceFeedbackTickSkip:
        inc     CurrentCar
        lda     CurrentCar
        cmpa    #SURFACE_FEEDBACK_COUNT
        blo     UpdateSurfaceFeedbackTickNext

        clr     CurrentCar
UpdateSurfaceFeedbackDrawNext:
        ldb     CurrentCar
        ldx     #SurfaceFeedbackTimer
        tst     b,x
        beq     UpdateSurfaceFeedbackDrawSkip
        jsr     DrawSurfaceFeedbackSlot
UpdateSurfaceFeedbackDrawSkip:
        inc     CurrentCar
        lda     CurrentCar
        cmpa    #SURFACE_FEEDBACK_COUNT
        blo     UpdateSurfaceFeedbackDrawNext
        jmp     SpawnPlayerSurfaceFeedback

; Curb impact dust has priority. Otherwise, high-speed braking or steering
; emits a spaced skid mark; heading comparison also makes this visible while
; the title's unattended demonstration drives player car zero.
SpawnPlayerSurfaceFeedback:
        lda     RacePhase
        cmpa    #RACE_PHASE_ACTIVE
        lbne    SpawnPlayerSurfaceFeedbackDone
        lda     PlayerTrackEscape
        cmpa    #PLAYER_TRACK_ESCAPE_FRAMES
        beq     SpawnPlayerSurfaceDust
        tst     PlayerCrashState
        lbne    SpawnPlayerSurfaceFeedbackDone
        tst     CarAirTimer
        lbne    SpawnPlayerSurfaceFeedbackDone
        lda     CarSpeed
        cmpa    #SKID_MIN_SPEED
        lblo    SpawnPlayerSurfaceFeedbackDone
        lda     Dpad_Held
        anda    #DPAD_DOWN_MASK+DPAD_LEFT_MASK+DPAD_RIGHT_MASK
        bne     SpawnPlayerSurfaceSkid
        lda     CarHeading
        cmpa    CarDrawHeading
        lbeq    SpawnPlayerSurfaceFeedbackDone
SpawnPlayerSurfaceSkid:
        lda     FrameCounter
        bita    #$01
        lbne    SpawnPlayerSurfaceFeedbackDone
        lda     #SURFACE_FEEDBACK_SKID
        bra     SpawnPlayerSurfaceFeedbackKindReady
SpawnPlayerSurfaceDust:
        lda     #SURFACE_FEEDBACK_DUST
SpawnPlayerSurfaceFeedbackKindReady:
        sta     PhysicsDelta

        ; Search from the round-robin cursor. Skipping a mark when all three
        ; slots are live is cheaper and cleaner than destroying a fresh trail.
        lda     #SURFACE_FEEDBACK_COUNT
        sta     RenderRows
        ldb     SurfaceFeedbackNext
SpawnPlayerSurfaceFeedbackFindSlot:
        stb     CurrentCar
        ldx     #SurfaceFeedbackTimer
        tst     b,x
        beq     SpawnPlayerSurfaceFeedbackSlotReady
        incb
        cmpb    #SURFACE_FEEDBACK_COUNT
        blo     SpawnPlayerSurfaceFeedbackSlotAdvanced
        clrb
SpawnPlayerSurfaceFeedbackSlotAdvanced:
        dec     RenderRows
        bne     SpawnPlayerSurfaceFeedbackFindSlot
        rts

SpawnPlayerSurfaceFeedbackSlotReady:
        incb
        cmpb    #SURFACE_FEEDBACK_COUNT
        blo     SpawnPlayerSurfaceFeedbackNextReady
        clrb
SpawnPlayerSurfaceFeedbackNextReady:
        stb     SurfaceFeedbackNext

        ; Start from the previously drawn player position and move three pixels
        ; toward the rear. The compact signed tables avoid a direction branch.
        ldd     CarDrawX
        addd    #3
        std     PhysicsPixelX
        ldb     CarHeading
        ldx     #SurfaceRearOffsetX
        ldb     b,x
        sex
        addd    PhysicsPixelX
        std     PhysicsPixelX
        ldb     CurrentCar
        lslb
        ldx     #SurfaceFeedbackX
        leax    b,x
        ldd     PhysicsPixelX
        std     ,x

        lda     CarDrawY
        adda    #3
        ldb     CarHeading
        ldx     #SurfaceRearOffsetY
        adda    b,x
        sta     PhysicsPixelY
        anda    #$07
        cmpa    #$07
        bne     SpawnPlayerSurfaceFeedbackYReady
        dec     PhysicsPixelY
SpawnPlayerSurfaceFeedbackYReady:
        ldb     CurrentCar
        ldx     #SurfaceFeedbackY
        lda     PhysicsPixelY
        sta     b,x
        ldx     #SurfaceFeedbackKind
        lda     PhysicsDelta
        sta     b,x
        ldx     #SurfaceFeedbackTimer
        lda     #SURFACE_FEEDBACK_FRAMES
        sta     b,x
        jmp     DrawSurfaceFeedbackSlot
SpawnPlayerSurfaceFeedbackDone:
        rts

; Restore the one 8x8 static cell containing this two-scanline overlay.
RestoreSurfaceFeedbackSlot:
        ldb     CurrentCar
        lslb
        ldx     #SurfaceFeedbackX
        ldd     b,x
        std     PhysicsPixelX
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        stb     RenderColumn
        ldb     CurrentCar
        ldx     #SurfaceFeedbackY
        lda     b,x
        sta     PhysicsPixelY
        lsra
        lsra
        lsra
        tfr     a,b
        lda     RenderColumn
        jsr     SurfaceFeedbackOverlapsPlayer
        bcs     RestoreSurfaceFeedbackSlotDone
        lda     RenderColumn
        ldb     PhysicsPixelY
        lsrb
        lsrb
        lsrb
        jsr     DrawStaticTrackCell
        rts
RestoreSurfaceFeedbackSlotDone:
        rts

; Draw a one-pixel-wide black skid or a two-pixel-wide sand-coloured puff on
; two adjacent scanlines. Attribute writes retain the underlying background.
DrawSurfaceFeedbackSlot:
        ldb     CurrentCar
        lslb
        ldx     #SurfaceFeedbackX
        ldd     b,x
        std     PhysicsPixelX
        lda     PhysicsPixelX+1
        anda    #$07
        sta     RenderPhase
        ldd     PhysicsPixelX
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        stb     RenderColumn

        ldb     CurrentCar
        ldx     #SurfaceFeedbackY
        lda     b,x
        sta     PhysicsPixelY
        adda    #TRACK_SCREEN_ROW*TEXT_CELL_HEIGHT
        ldb     #VIDEO_BYTES_PER_ROW
        mul
        addb    RenderColumn
        adca    #0
        std     RenderAddress

        ; The MO5 foreground attribute covers a complete eight-pixel byte. Do
        ; not let a rear skid/dust pixel recolour any scanline occupied by the
        ; player; the timed mark becomes visible as soon as the car moves clear.
        jsr     SurfaceFeedbackOverlapsPlayer
        bcs     DrawSurfaceFeedbackSlotDone

        ldb     CurrentCar
        ldx     #SurfaceFeedbackKind
        lda     b,x
        sta     RenderColor
        ldb     RenderPhase
        cmpa    #SURFACE_FEEDBACK_DUST
        beq     DrawSurfaceFeedbackDustMask
        ldx     #PixelBitMasks
        bra     DrawSurfaceFeedbackMaskReady
DrawSurfaceFeedbackDustMask:
        ldx     #SurfaceWideMasks
DrawSurfaceFeedbackMaskReady:
        lda     b,x
        sta     PhysicsDelta

        ldx     RenderAddress
        jsr     SelectBitmapPlane
        lda     PhysicsDelta
        ora     ,x
        sta     ,x
        leax    VIDEO_BYTES_PER_ROW,x
        lda     PhysicsDelta
        ora     ,x
        sta     ,x

        ldx     RenderAddress
        jsr     SelectColorPlane
        lda     SelectedRoadColor
        anda    #$F0                    ; Contrasting road detail, including on black asphalt.
        ldb     RenderColor
        cmpb    #SURFACE_FEEDBACK_DUST
        bne     DrawSurfaceFeedbackColorReady
        lda     #COLOR_DUST
DrawSurfaceFeedbackColorReady:
        sta     RenderColor
        lda     ,x
        anda    #$0F
        ora     RenderColor
        sta     ,x
        leax    VIDEO_BYTES_PER_ROW,x
        lda     ,x
        anda    #$0F
        ora     RenderColor
        sta     ,x
        jmp     SelectBitmapPlane
DrawSurfaceFeedbackSlotDone:
        jmp     SelectBitmapPlane

; Carry set when the feedback byte/two-row span intersects the player's current
; 8x8 video-byte footprint. This is stricter than pixel overlap because colour
; attributes are shared by every set bit in the byte.
SurfaceFeedbackOverlapsPlayer:
        ldd     CarXFixed
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        stb     FootprintLeft
        stb     FootprintRight
        lda     CarXFixed+1
        lsra
        lsra
        lsra
        anda    #$07
        beq     SurfaceFeedbackPlayerXReady
        inc     FootprintRight
SurfaceFeedbackPlayerXReady:
        ldd     CarYFixed
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        stb     FootprintTop
        addb    #CAR_SPRITE_HEIGHT-1
        stb     FootprintBottom

        lda     PhysicsPixelY
        inca
        cmpa    FootprintTop
        blo     SurfaceFeedbackOutsidePlayer
        lda     PhysicsPixelY
        cmpa    FootprintBottom
        bhi     SurfaceFeedbackOutsidePlayer
        lda     RenderColumn
        cmpa    FootprintLeft
        blo     SurfaceFeedbackOutsidePlayer
        cmpa    FootprintRight
        bhi     SurfaceFeedbackOutsidePlayer
        orcc    #$01
        rts
SurfaceFeedbackOutsidePlayer:
        andcc   #$FE
        rts

; Carry set with U/DrawCellColor selected when the cell belongs to an
; elevation overlay.
SelectTrackFeatureCell:
        lda     TrackIndex
        cmpa    #CIRCUIT_VERTICAL_RAMP_INDEX
        beq     SelectVerticalRampFeatureCell
        cmpa    #CIRCUIT_RAMP_INDEX
        beq     SelectRampFeatureCell
        bra     SelectTrackFeatureCellNone

SelectVerticalRampFeatureCell:
        lda     RenderColumn
        cmpa    #18
        blo     SelectTrackFeatureCellNone
        cmpa    #22
        bhs     SelectTrackFeatureCellNone
        lda     RenderRow
        cmpa    #8
        beq     SelectVerticalRampNorth
        cmpa    #13
        bne     SelectTrackFeatureCellNone
        ldu     #CellRampSouth
        bra     SelectVerticalRampFeatureReady
SelectVerticalRampNorth:
        ldu     #CellRampNorth
SelectVerticalRampFeatureReady:
        lda     SelectedLineColor
        sta     DrawCellColor
        orcc    #$01
        rts

SelectRampFeatureCell:
        lda     RenderRow
        cmpa    #8
        blo     SelectTrackFeatureCellNone
        cmpa    #11
        bhs     SelectTrackFeatureCellNone
        lda     RenderColumn
        cmpa    #21
        beq     SelectRampWestFace
        cmpa    #24
        bne     SelectTrackFeatureCellNone
        ldu     #CellRampEast
        bra     SelectRampFeatureReady
SelectRampWestFace:
        ldu     #CellRampWest
SelectRampFeatureReady:
        lda     SelectedLineColor
        sta     DrawCellColor
        orcc    #$01
        rts
SelectTrackFeatureCellNone:
        andcc   #$FE
        rts

DrawCars:
        ; Draw the three drones first, then the yellow human car. The MO5
        ; color attribute spans a whole video byte, so final priority is the
        ; only reliable way to keep the controlled car visible in an overlap.
        lda     #1
        sta     CurrentCar
DrawCarsDroneNext:
        jsr     DrawCurrentCar
        inc     CurrentCar
        lda     CurrentCar
        cmpa    #CAR_COUNT
        blo     DrawCarsDroneNext
        clr     CurrentCar
        jsr     DrawCurrentCar
        jsr     DrawHelicopters
        lda     #1
        sta     CarsDrawn
        rts

DrawCurrentCar:
        jsr     GetCurrentCarPixel

        ; Lift an airborne ramp car through a small symmetric visual arc while
        ; retaining its ground-plane coordinates for physics and landing.
        ldb     CurrentCar
        ldx     #CarAirTimer
        lda     b,x
        beq     DrawCurrentCarSaveFootprint
        cmpa    #RAMP_AIR_FRAMES/2
        bls     DrawCurrentCarAirHeightReady
        nega
        adda    #RAMP_AIR_FRAMES
DrawCurrentCarAirHeightReady:
        lsra
        sta     PhysicsDelta
        lda     TrackIndex
        cmpa    #CIRCUIT_VERTICAL_RAMP_INDEX
        beq     DrawCurrentCarVerticalAirOffset
        lda     PhysicsPixelY
        suba    PhysicsDelta
        sta     PhysicsPixelY
        bra     DrawCurrentCarSaveFootprint
DrawCurrentCarVerticalAirOffset:
        ldd     PhysicsPixelX
        subb    PhysicsDelta
        sbca    #0
        std     PhysicsPixelX

DrawCurrentCarSaveFootprint:
        ; Save the exact footprint for next frame's static-cell restoration.
        ldb     CurrentCar
        lslb
        ldx     #CarDrawX
        leax    b,x
        ldd     PhysicsPixelX
        std     ,x
        ldb     CurrentCar
        ldx     #CarDrawY
        lda     PhysicsPixelY
        sta     b,x
        ldx     #CarHeading
        lda     b,x
        ldx     #CarDrawHeading
        sta     b,x

DrawCurrentCarSelectSprite:

        ; The disabled car becomes a flame only during the initial impact.
        ; Once the helicopter enters, the normal car remains visible as a
        ; separate object beneath the aircraft.
        ldb     CurrentCar
        ldx     #CarCrashState
        lda     b,x
        cmpa    #PLAYER_CRASH_FLAME
        bne     DrawCurrentCarSelectHeading
        ldu     #FlameSpriteMasks
        ldx     #CarCrashTimer
        lda     b,x
        bita    #$04
        beq     DrawCurrentCarSpriteReady
        leau    8,u
        bra     DrawCurrentCarSpriteReady

        ; Select normal heading art.
DrawCurrentCarSelectHeading:
        ldb     CurrentCar
        ldx     #CarHeading
        lda     b,x
        ldb     #8
        mul
        ldu     #CarSpriteMasks
        leau    d,u
DrawCurrentCarSpriteReady:
        stu     RenderSpritePointer

        lda     PhysicsPixelX+1
        anda    #$07
        sta     RenderPhase
        ldd     PhysicsPixelX
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        stb     RenderColumn

        lda     PhysicsPixelY
        adda    #TRACK_SCREEN_ROW*TEXT_CELL_HEIGHT
        ldb     #VIDEO_BYTES_PER_ROW
        mul
        addb    RenderColumn
        adca    #0
        std     RenderAddress

        ldb     CurrentCar
        lslb
        ldx     #CarRenderAddress
        leax    b,x
        ldd     RenderAddress
        std     ,x

        ldb     CurrentCar
        ldx     #CarCrashState
        lda     b,x
        cmpa    #PLAYER_CRASH_FLAME
        bne     DrawCurrentCarSelectNormalColor
        lda     #COLOR_FLAME
        bra     DrawCurrentCarColorReady
DrawCurrentCarSelectNormalColor:
        ldb     CurrentCar
        ldx     #CarColors
        lda     b,x
DrawCurrentCarColorReady:
        sta     RenderColor

        ; OR eight shifted bitmap rows.
        ldy     RenderSpritePointer
        ldx     RenderAddress
        jsr     SelectBitmapPlane
        lda     #8
        sta     RenderRows
DrawCurrentCarBitmap:
        lda     RenderPhase
        sta     PhysicsDelta
        lda     ,y+
        clrb
        tst     PhysicsDelta
        beq     DrawCurrentCarShifted
DrawCurrentCarShift:
        lsra
        rorb
        dec     PhysicsDelta
        bne     DrawCurrentCarShift
DrawCurrentCarShifted:
        ora     ,x
        orb     1,x
        std     ,x
        leax    VIDEO_BYTES_PER_ROW,x
        dec     RenderRows
        bne     DrawCurrentCarBitmap

        ; Replace only the foreground nibble.
        ldx     RenderAddress
        jsr     SelectColorPlane
        lda     #8
        sta     RenderRows
DrawCurrentCarColor:
        lda     ,x
        anda    #$0F
        ora     RenderColor
        sta     ,x
        tst     RenderPhase
        beq     DrawCurrentCarColorLeftOnly
        lda     1,x
        anda    #$0F
        ora     RenderColor
        sta     1,x
DrawCurrentCarColorLeftOnly:
        leax    VIDEO_BYTES_PER_ROW,x
        dec     RenderRows
        bne     DrawCurrentCarColor
        jmp     SelectBitmapPlane

; Helicopters use their own position and restoration footprint, allowing the
; disabled or carried car to remain visible underneath them.
DrawHelicopters:
        clr     CurrentCar
DrawHelicoptersNext:
        ldb     CurrentCar
        ldx     #CarCrashState
        lda     b,x
        cmpa    #PLAYER_CRASH_HELICOPTER_ENTER
        blo     DrawHelicoptersSkip
        cmpa    #PLAYER_CRASH_HELICOPTER_EXIT
        bhi     DrawHelicoptersSkip
        jsr     DrawCurrentHelicopter
DrawHelicoptersSkip:
        inc     CurrentCar
        lda     CurrentCar
        cmpa    #CAR_COUNT
        blo     DrawHelicoptersNext
        clr     CurrentCar
        rts

DrawCurrentHelicopter:
        ; Convert this helicopter's fixed-point position to track pixels.
        ldb     CurrentCar
        lslb
        ldx     #CarHelicopterXFixed
        ldd     b,x
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        std     PhysicsPixelX

        ldb     CurrentCar
        lslb
        ldx     #CarHelicopterYFixed
        ldd     b,x
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        stb     PhysicsPixelY

        ; Save the exact footprint for restoration on the next frame.
        ldb     CurrentCar
        ldx     #HelicopterDrawn
        lda     #1
        sta     b,x
        lslb
        ldx     #HelicopterDrawX
        leax    b,x
        ldd     PhysicsPixelX
        std     ,x
        ldb     CurrentCar
        ldx     #HelicopterDrawY
        lda     PhysicsPixelY
        sta     b,x

        ldu     #HelicopterSpriteMasks
        lda     FrameCounter
        bita    #$02
        beq     DrawCurrentHelicopterSpriteReady
        leau    8,u
DrawCurrentHelicopterSpriteReady:
        stu     RenderSpritePointer

        lda     PhysicsPixelX+1
        anda    #$07
        sta     RenderPhase
        ldd     PhysicsPixelX
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        stb     RenderColumn

        lda     PhysicsPixelY
        adda    #TRACK_SCREEN_ROW*TEXT_CELL_HEIGHT
        ldb     #VIDEO_BYTES_PER_ROW
        mul
        addb    RenderColumn
        adca    #0
        std     RenderAddress

        ; OR eight shifted helicopter bitmap rows.
        ldy     RenderSpritePointer
        ldx     RenderAddress
        jsr     SelectBitmapPlane
        lda     #8
        sta     RenderRows
DrawCurrentHelicopterBitmap:
        lda     RenderPhase
        sta     PhysicsDelta
        lda     ,y+
        clrb
        tst     PhysicsDelta
        beq     DrawCurrentHelicopterShifted
DrawCurrentHelicopterShift:
        lsra
        rorb
        dec     PhysicsDelta
        bne     DrawCurrentHelicopterShift
DrawCurrentHelicopterShifted:
        ora     ,x
        orb     1,x
        std     ,x
        leax    VIDEO_BYTES_PER_ROW,x
        dec     RenderRows
        bne     DrawCurrentHelicopterBitmap

        ; Replace only the foreground color nibble.
        ldx     RenderAddress
        jsr     SelectColorPlane
        lda     #8
        sta     RenderRows
DrawCurrentHelicopterColor:
        lda     ,x
        anda    #$0F
        ora     #COLOR_HELICOPTER
        sta     ,x
        tst     RenderPhase
        beq     DrawCurrentHelicopterColorLeftOnly
        lda     1,x
        anda    #$0F
        ora     #COLOR_HELICOPTER
        sta     1,x
DrawCurrentHelicopterColorLeftOnly:
        leax    VIDEO_BYTES_PER_ROW,x
        dec     RenderRows
        bne     DrawCurrentHelicopterColor
        jmp     SelectBitmapPlane
