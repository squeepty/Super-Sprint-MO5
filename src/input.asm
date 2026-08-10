;==============================================================================
; Normalized keyboard and one-button joystick input
;==============================================================================

InitInput:
        jsr     InitJoypadPia
        ldd     #$0000
        std     Input_Read
        std     Input_Held
        std     Input_Press
        rts

InitJoypadPia:
        lda     JOYPAD_CRA
        anda    #$FB
        sta     JOYPAD_CRA
        clrb
        stb     JOYPAD_DPAD_PORT
        ora     #$04
        sta     JOYPAD_CRA

        lda     JOYPAD_CRB
        anda    #$FB
        sta     JOYPAD_CRB
        clrb
        stb     JOYPAD_FIRE_PORT
        ora     #$04
        sta     JOYPAD_CRB
        rts

ReadInput:
        ldd     #$0000
        std     Input_Read
        jsr     ReadJoypadHardware
        jsr     ReadKeyboardHardware

        ldd     Input_Held
        eora    Dpad_Read
        eorb    Action_Read
        anda    Dpad_Read
        andb    Action_Read
        std     Input_Press

        ldd     Input_Read
        std     Input_Held
        rts

ReadJoypadHardware:
        lda     JOYPAD_DPAD_PORT
        coma
        anda    #$0F
        ora     Dpad_Read
        sta     Dpad_Read

        lda     JOYPAD_FIRE_PORT
        coma
        anda    #JOYPAD_FIRE_MASK
        beq     ReadJoypadDone
        lda     Action_Read
        ora     #ACTION_THROTTLE_MASK
        sta     Action_Read
ReadJoypadDone:
        rts

ReadKeyboardHardware:
        lda     #KEY_CURSOR_UP_SELECTOR
        jsr     ReadKeyboardSelector
        beq     ReadKeyboardUpPressed
        lda     #KEY_UP_SELECTOR
        jsr     ReadKeyboardSelector
        bne     ReadKeyboardDown
ReadKeyboardUpPressed:
        lda     Dpad_Read
        ora     #DPAD_UP_MASK
        sta     Dpad_Read

ReadKeyboardDown:
        lda     #KEY_CURSOR_DOWN_SELECTOR
        jsr     ReadKeyboardSelector
        beq     ReadKeyboardDownPressed
        lda     #KEY_DOWN_SELECTOR
        jsr     ReadKeyboardSelector
        bne     ReadKeyboardLeft
ReadKeyboardDownPressed:
        lda     Dpad_Read
        ora     #DPAD_DOWN_MASK
        sta     Dpad_Read

ReadKeyboardLeft:
        lda     #KEY_CURSOR_LEFT_SELECTOR
        jsr     ReadKeyboardSelector
        beq     ReadKeyboardLeftPressed
        lda     #KEY_LEFT_SELECTOR
        jsr     ReadKeyboardSelector
        bne     ReadKeyboardRight
ReadKeyboardLeftPressed:
        lda     Dpad_Read
        ora     #DPAD_LEFT_MASK
        sta     Dpad_Read

ReadKeyboardRight:
        lda     #KEY_CURSOR_RIGHT_SELECTOR
        jsr     ReadKeyboardSelector
        beq     ReadKeyboardRightPressed
        lda     #KEY_RIGHT_SELECTOR
        jsr     ReadKeyboardSelector
        bne     ReadKeyboardThrottle
ReadKeyboardRightPressed:
        lda     Dpad_Read
        ora     #DPAD_RIGHT_MASK
        sta     Dpad_Read

ReadKeyboardThrottle:
        lda     #KEY_THROTTLE_SELECTOR
        jsr     ReadKeyboardSelector
        bne     ReadKeyboardQuit
        lda     Action_Read
        ora     #ACTION_THROTTLE_MASK
        sta     Action_Read

ReadKeyboardQuit:
        lda     #KEY_QUIT_SELECTOR
        jsr     ReadKeyboardSelector
        bne     ReadKeyboardDone
        lda     Action_Read
        ora     #ACTION_QUIT_MASK
        sta     Action_Read
ReadKeyboardDone:
        rts

; Input: A = keyboard-matrix selector. Z is set for an active-low key.
ReadKeyboardSelector:
        sta     KEYBOARD_PORT
        ; Prime the PIA/matrix after changing selectors.  The cursor keys are
        ; the first reads in their alias pairs, while Q/D naturally received
        ; another selector/read cycle; sampling twice makes both paths stable.
        lda     KEYBOARD_PORT
        lda     KEYBOARD_PORT
        bita    #$80
        rts

Input_Read:
Dpad_Read:
        fcb     0
Action_Read:
        fcb     0
Input_Held:
Dpad_Held:
        fcb     0
Action_Held:
        fcb     0
Input_Press:
Dpad_Press:
        fcb     0
Action_Press:
        fcb     0
