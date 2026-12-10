;==============================================================================
; Track loading and pixel-mask collision
;==============================================================================

LoadSelectedTrack:
        ; Resolve the selected circuit's authored map and drone racing line.
        lda     TrackIndex
        lsla
        lsla
        ldx     #CircuitPalettes
        leax    a,x
        ldd     ,x
        std     SelectedGrassColor
        ldd     2,x
        std     SelectedCurbColor

        lda     TrackIndex
        lsla
        sta     TrackDataOffset

        ldb     TrackDataOffset
        ldx     #CircuitTrackPointers
        ldd     b,x
        std     SelectedTrackPointer
        ldb     TrackDataOffset
        ldx     #CircuitAiWaypointXPointers
        ldd     b,x
        std     SelectedAiWaypointXPointer
        ldb     TrackDataOffset
        ldx     #CircuitAiWaypointYPointers
        ldd     b,x
        std     SelectedAiWaypointYPointer
        ldb     TrackDataOffset
        ldx     #CircuitAiWaypointSpeedPointers
        ldd     b,x
        std     SelectedAiWaypointSpeedPointer
        ifdef   CLASSIC_TRACKS
        ldb     TrackDataOffset
        ldx     #CircuitPlayerGateXPointers
        ldd     b,x
        std     SelectedPlayerGateXPointer
        ldb     TrackDataOffset
        ldx     #CircuitPlayerGateYPointers
        ldd     b,x
        std     SelectedPlayerGateYPointer
        else
        lda     TrackIndex
        ldb     #PLAYER_GATE_COUNT*WIDE_GATE_BOUNDS_SIZE
        mul
        addd    #WidePlayerGateBounds
        std     SelectedPlayerGateBoundsPointer
        endc
        ldb     TrackDataOffset
        ldx     #CircuitPlayerRecoveryXPointers
        ldd     b,x
        std     SelectedPlayerRecoveryXPointer
        ldb     TrackDataOffset
        ldx     #CircuitPlayerRecoveryYPointers
        ldd     b,x
        std     SelectedPlayerRecoveryYPointer
        ldb     TrackDataOffset
        ldx     #CircuitPlayerGateHeadingPointers
        ldd     b,x
        std     SelectedPlayerGateHeadingPointer

        ldx     SelectedTrackPointer
        ldu     #ActiveTrackMap
        ldy     #TRACK_CELL_COUNT/8
LoadSelectedTrackNext:
        ldb     ,x+
        lda     #8
LoadSelectedTrackBit:
        clr     ,u
        lslb
        rol     ,u+
        deca
        bne     LoadSelectedTrackBit
        leay    -1,y
        bne     LoadSelectedTrackNext
        rts

; Input: X = track-local pixel X (0-319), B = track-local pixel Y (0-175).
; Output: carry clear when the selected pixel is drivable; carry set when the
; pixel is blocked or outside the playfield.
ProbeTrackPixel:
        stx     ProbePixelX
        stb     ProbePixelY
        cmpx    #TRACK_PIXEL_WIDTH
        bhs     ProbeTrackPixelBlocked
        cmpb    #TRACK_PIXEL_HEIGHT
        bhs     ProbeTrackPixelBlocked

        ; Compute (y >> 3) * 40.
        lda     ProbePixelY
        lsra
        lsra
        lsra
        ldb     #TRACK_WIDTH_CELLS
        mul
        std     ProbeMapOffset

        ; Add x >> 3 to obtain the active-map tile offset.
        ldd     ProbePixelX
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        addd    ProbeMapOffset
        ldu     #ActiveTrackMap
        lda     d,u

        ; Select the collision byte for the tile and pixel row.
        ldb     #8
        mul
        ldu     #TrackCollisionTiles
        leau    d,u
        ldb     ProbePixelY
        andb    #$07
        clra
        leau    d,u
        lda     ,u

        ; Test the horizontal pixel bit.
        ldb     ProbePixelX+1
        andb    #$07
        ldx     #PixelBitMasks
        anda    b,x
        beq     ProbeTrackPixelBlocked
        andcc   #$FE
        rts

ProbeTrackPixelBlocked:
        orcc    #$01
        rts
