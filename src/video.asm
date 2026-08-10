;==============================================================================
; MO5 banked-video and compact-font primitives
;==============================================================================

SelectBitmapPlane:
        lda     VIDEO_BANK_SELECT
        ora     #$01
        sta     VIDEO_BANK_SELECT
        rts

SelectColorPlane:
        lda     VIDEO_BANK_SELECT
        anda    #$FE
        sta     VIDEO_BANK_SELECT
        rts

ClearScreen:
        jsr     SelectBitmapPlane
        ldx     #VIDEO_BITMAP_BASE
        ldd     #$0000
        ldy     #VIDEO_BITMAP_WORDS
ClearBitmapLoop:
        std     ,x++
        leay    -1,y
        bne     ClearBitmapLoop

        jsr     SelectColorPlane
        ldx     #VIDEO_COLOR_BASE
        ldb     #COLOR_BACKGROUND
        ldy     #VIDEO_COLOR_BYTES
ClearColorLoop:
        stb     ,x+
        leay    -1,y
        bne     ClearColorLoop

        jsr     SelectBitmapPlane
        rts

; Input: A = text column, B = text row.
; Output: X = byte address in the selected video plane.
CellAddress:
        sta     CellAddressColumn
        lda     #4*VIDEO_BYTES_PER_ROW
        mul
        lslb
        rola
        addd    #VIDEO_BITMAP_BASE
CellAddressColumn equ *-1
        tfr     d,x
        rts

; Input: U = eight bitmap bytes, A/B = cell column/row.
DrawCellPattern:
        jsr     CellAddress
        jsr     SelectBitmapPlane

        leax    120,x
        pulu    d
        sta     -120,x
        stb     -80,x
        pulu    d
        sta     -40,x
        stb     ,x
        pulu    d
        sta     40,x
        stb     80,x
        pulu    d
        sta     120,x
        stb     160,x

        dec     VIDEO_BANK_SELECT
        lda     DrawCellColor
        sta     -120,x
        sta     -80,x
        sta     -40,x
        sta     ,x
        sta     40,x
        sta     80,x
        sta     120,x
        sta     160,x
        inc     VIDEO_BANK_SELECT
        rts

; Input: U = zero-terminated ASCII, A/B = starting cell column/row.
DrawString:
        jsr     CellAddress
DrawStringNext:
        lda     ,u+
        beq     DrawStringDone
        pshs    x,u
        jsr     DrawGlyphAtX
        puls    x,u
        leax    1,x
        bra     DrawStringNext
DrawStringDone:
        rts

; Input: A = ASCII, X = top-left destination byte.
DrawGlyphAtX:
        cmpa    #' '
        beq     DrawGlyphSpace
        cmpa    #'-'
        beq     DrawGlyphDash
        cmpa    #':'
        beq     DrawGlyphColon
        cmpa    #'/'
        beq     DrawGlyphSlash
        cmpa    #'0'
        blo     DrawGlyphFallback
        cmpa    #'9'
        bls     DrawGlyphDigit
        cmpa    #'A'
        blo     DrawGlyphFallback
        cmpa    #'Z'
        bhi     DrawGlyphFallback
        suba    #'A'
        ldb     #8
        mul
        ldu     #GlyphLetters
        leau    d,u
        bra     DrawGlyphCopy

DrawGlyphDigit:
        suba    #'0'
        ldb     #8
        mul
        ldu     #GlyphDigits
        leau    d,u
        bra     DrawGlyphCopy
DrawGlyphSpace:
        ldu     #GlyphSpace
        bra     DrawGlyphCopy
DrawGlyphDash:
        ldu     #GlyphDash
        bra     DrawGlyphCopy
DrawGlyphColon:
        ldu     #GlyphColon
        bra     DrawGlyphCopy
DrawGlyphSlash:
        ldu     #GlyphSlash
        bra     DrawGlyphCopy
DrawGlyphFallback:
        ldu     #GlyphFallback

DrawGlyphCopy:
        pshs    x
        ldb     #8
DrawGlyphCopyRow:
        lda     ,u+
        sta     ,x
        leax    VIDEO_BYTES_PER_ROW,x
        decb
        bne     DrawGlyphCopyRow

        puls    x
        pshs    x
        jsr     SelectColorPlane
        lda     TextColor
        ldb     #8
DrawGlyphColorRow:
        sta     ,x
        leax    VIDEO_BYTES_PER_ROW,x
        decb
        bne     DrawGlyphColorRow
        jsr     SelectBitmapPlane
        puls    x
        rts

DrawCellColor:
        fcb     COLOR_TEXT
TextColor:
        fcb     COLOR_TEXT

GlyphSpace:
        fcb     $00,$00,$00,$00,$00,$00,$00,$00
GlyphDash:
        fcb     $00,$00,$00,$7E,$00,$00,$00,$00
GlyphColon:
        fcb     $00,$18,$18,$00,$00,$18,$18,$00
GlyphSlash:
        fcb     $02,$06,$0C,$18,$30,$60,$40,$00
GlyphFallback:
        fcb     $3C,$66,$06,$0C,$18,$00,$18,$00

GlyphDigits:
        fcb     $3C,$66,$6E,$76,$66,$66,$3C,$00
        fcb     $18,$38,$18,$18,$18,$18,$7E,$00
        fcb     $3C,$66,$06,$0C,$30,$60,$7E,$00
        fcb     $3C,$66,$06,$1C,$06,$66,$3C,$00
        fcb     $0C,$1C,$3C,$6C,$7E,$0C,$0C,$00
        fcb     $7E,$60,$7C,$06,$06,$66,$3C,$00
        fcb     $3C,$66,$60,$7C,$66,$66,$3C,$00
        fcb     $7E,$06,$0C,$18,$30,$30,$30,$00
        fcb     $3C,$66,$66,$3C,$66,$66,$3C,$00
        fcb     $3C,$66,$66,$3E,$06,$66,$3C,$00

GlyphLetters:
        fcb     $18,$3C,$66,$66,$7E,$66,$66,$00
        fcb     $7C,$66,$66,$7C,$66,$66,$7C,$00
        fcb     $3C,$66,$60,$60,$60,$66,$3C,$00
        fcb     $78,$6C,$66,$66,$66,$6C,$78,$00
        fcb     $7E,$60,$60,$7C,$60,$60,$7E,$00
        fcb     $7E,$60,$60,$7C,$60,$60,$60,$00
        fcb     $3C,$66,$60,$6E,$66,$66,$3C,$00
        fcb     $66,$66,$66,$7E,$66,$66,$66,$00
        fcb     $7E,$18,$18,$18,$18,$18,$7E,$00
        fcb     $1E,$0C,$0C,$0C,$6C,$6C,$38,$00
        fcb     $66,$6C,$78,$70,$78,$6C,$66,$00
        fcb     $60,$60,$60,$60,$60,$60,$7E,$00
        fcb     $63,$77,$7F,$6B,$63,$63,$63,$00
        fcb     $66,$76,$7E,$7E,$6E,$66,$66,$00
        fcb     $3C,$66,$66,$66,$66,$66,$3C,$00
        fcb     $7C,$66,$66,$7C,$60,$60,$60,$00
        fcb     $3C,$66,$66,$66,$6E,$3C,$06,$00
        fcb     $7C,$66,$66,$7C,$78,$6C,$66,$00
        fcb     $3C,$66,$60,$3C,$06,$66,$3C,$00
        fcb     $7E,$18,$18,$18,$18,$18,$18,$00
        fcb     $66,$66,$66,$66,$66,$66,$3C,$00
        fcb     $66,$66,$66,$66,$66,$3C,$18,$00
        fcb     $63,$63,$63,$6B,$7F,$77,$63,$00
        fcb     $66,$66,$3C,$18,$3C,$66,$66,$00
        fcb     $66,$66,$3C,$18,$18,$18,$18,$00
        fcb     $7E,$06,$0C,$18,$30,$60,$7E,$00
