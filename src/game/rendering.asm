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
        ldu     #TitleControlText
        lda     #5
        ldb     #14
        jsr     DrawString
        ldu     #TitleThrottleText
        lda     #9
        ldb     #15
        jsr     DrawString
        jsr     DrawTitleCircuitSelection

        lda     #COLOR_TITLE
        sta     TextColor
        ldu     #StartText
        lda     #10
        ldb     #23
        jsr     DrawString
        jmp     InitTitleCars

DrawTitleCircuitSelection:
        lda     #COLOR_TITLE
        sta     TextColor
        ldu     #TitleTrackText
        lda     #5
        ldb     #18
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
        ; Advance against saved positions while the old sprites remain on
        ; screen, then keep erasure and redraw back-to-back.
        clr     CurrentCar
UpdateTitleCarsMoveNext:
        jsr     AdvanceTitleCar
        inc     CurrentCar
        lda     CurrentCar
        cmpa    #CAR_COUNT
        blo     UpdateTitleCarsMoveNext

        clr     CurrentCar
UpdateTitleCarsEraseNext:
        jsr     EraseTitleCar
        inc     CurrentCar
        lda     CurrentCar
        cmpa    #CAR_COUNT
        blo     UpdateTitleCarsEraseNext

        clr     CurrentCar
UpdateTitleCarsDrawNext:
        jsr     DrawTitleCar
        inc     CurrentCar
        lda     CurrentCar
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

; Eight exact circuit maps surround the selector. Each 40x22 ASCII map is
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
        lda     #11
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

; Input: U = 40x22 ASCII map, A = screen-byte column, B = text row.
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
        jsr     PackTrackSelectionNibble
        sta     ,x
        sta     VIDEO_BYTES_PER_ROW,x
        leax    1,x
        jsr     PackTrackSelectionNibble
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

; Pack four ASCII road cells into one byte, doubling each horizontal bit.
PackTrackSelectionNibble:
        clr     MiniTrackBits
        ldb     #4
PackTrackSelectionNibbleNext:
        lsl     MiniTrackBits
        lsl     MiniTrackBits
        lda     ,u+
        cmpa    #'#'
        bne     PackTrackSelectionNibbleSkipRoad
        lda     MiniTrackBits
        ora     #$03
        sta     MiniTrackBits
PackTrackSelectionNibbleSkipRoad:
        decb
        bne     PackTrackSelectionNibbleNext
        lda     MiniTrackBits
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

        lda     #COLOR_GRASS
        sta     DrawCellColor
        ldu     #CellBlank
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
        lda     #COLOR_ROAD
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
        lda     #COLOR_CURB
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
        lda     #COLOR_LINE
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
        lda     #COLOR_LINE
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
        ldb     #7
        jsr     DrawStaticTrackCell
        lda     RenderColumn
        ldb     #12
        jsr     DrawStaticTrackCell
        inc     RenderColumn
        lda     RenderColumn
        cmpa    #22
        blo     DrawVerticalRampDetailsNext
        rts

DrawRampDetails:
        lda     #7
        sta     RenderRow
DrawRampDetailsNext:
        lda     #20
        ldb     RenderRow
        jsr     DrawStaticTrackCell
        lda     #23
        ldb     RenderRow
        jsr     DrawStaticTrackCell
        inc     RenderRow
        lda     RenderRow
        cmpa    #10
        blo     DrawRampDetailsNext
        rts

RefreshRaceHudValues:
        lda     RacePosition
        adda    #'0'
        sta     RaceHudText+17
        lda     CarSpeed
        lsra
        lsra
        lsra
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

; Runtime counters hold completed laps. Present the active lap as 1-4 and keep
; a finished car at 4 instead of allowing a fifth display value.
FormatRaceLapGlyph:
        cmpa    #RACE_LAPS
        bhs     FormatRaceLapGlyphReady
        inca
FormatRaceLapGlyphReady:
        adda    #'0'
        rts

DrawRaceHudInitial:
        jsr     RefreshRaceHudValues
        lda     #COLOR_TEXT
        sta     TextColor
        ldu     #RaceHudText
        clra
        clrb
        jsr     DrawString
        ldu     #RaceFieldText
        clra
        ldb     #1
        jsr     DrawString
        jmp     DrawRaceHudCars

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

; Redraw only the eight changing glyphs. Repainting two complete 40-column
; strings every few frames is unnecessarily expensive on a banked 1 MHz MO5.
UpdateRaceHud:
        jsr     RefreshRaceHudValues
        lda     #COLOR_TEXT
        sta     TextColor

        lda     #17
        clrb
        jsr     CellAddress
        lda     RaceHudText+17
        jsr     DrawGlyphAtX
        lda     #25
        clrb
        jsr     CellAddress
        lda     RaceHudText+25
        jsr     DrawGlyphAtX

        lda     #37
        clrb
        jsr     CellAddress
        lda     RaceHudText+37
        jsr     DrawGlyphAtX
        leax    1,x
        lda     RaceHudText+38
        jsr     DrawGlyphAtX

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
        lda     #COLOR_GRASS
        tst     ,x
        beq     DrawRaceStartCornerColorReady
        lda     #COLOR_ROAD
DrawRaceStartCornerColorReady:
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
        clr     RaceWarningActive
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
        lda     RacePosition
        adda    #'0'
        sta     StatusResultsText+20
        ldu     #StatusResultsText
        jmp     DrawRaceStatus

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
        beq     RestoreCurrentCarDone
        lda     FootprintLeft
        ldb     FootprintBottom
        jsr     DrawStaticTrackCell
        lda     FootprintRight
        cmpa    FootprintLeft
        beq     RestoreCurrentCarDone
        ldb     FootprintBottom
        jsr     DrawStaticTrackCell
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
        lda     #COLOR_LINE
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
        lda     #COLOR_LINE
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
        lda     #COLOR_GRASS
        sta     DrawCellColor
        ldu     #CellBlank
DrawStaticTrackPattern:
        lda     RenderColumn
        ldb     RenderRow
        addb    #TRACK_SCREEN_ROW
        jmp     DrawCellPattern
DrawStaticTrackCellDone:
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
        cmpa    #7
        beq     SelectVerticalRampNorth
        cmpa    #12
        bne     SelectTrackFeatureCellNone
        ldu     #CellRampSouth
        bra     SelectVerticalRampFeatureReady
SelectVerticalRampNorth:
        ldu     #CellRampNorth
SelectVerticalRampFeatureReady:
        lda     #COLOR_LINE
        sta     DrawCellColor
        orcc    #$01
        rts

SelectRampFeatureCell:
        lda     RenderRow
        cmpa    #7
        blo     SelectTrackFeatureCellNone
        cmpa    #10
        bhs     SelectTrackFeatureCellNone
        lda     RenderColumn
        cmpa    #20
        beq     SelectRampWestFace
        cmpa    #23
        bne     SelectTrackFeatureCellNone
        ldu     #CellRampEast
        bra     SelectRampFeatureReady
SelectRampWestFace:
        ldu     #CellRampWest
SelectRampFeatureReady:
        lda     #COLOR_LINE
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
