;==============================================================================
; Normalized keyboard and one-button joystick input
;==============================================================================

InitInput:
        jsr     InitJoypadPia
        ldd     #$0000
        std     Input_Read
        std     Input_Held
        std     Input_Press
        std     PlayerTwoHeld
        std     PlayerTwoPress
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
        jsr     ReadDevices
        ; Track P2's own press edges on every screen so holding a control
        ; across a transition cannot select or start a race a second time.
        lda     ControlMode
        beq     ReadSecondInactive
        cmpa    #MODE_KEYBOARD
        beq     ReadSecondSharedKeys
        cmpa    #MODE_MIXED
        beq     ReadSecondMixed
        ldd     JoyTwo
        bra     ReadSecondEdges
ReadSecondMixed:
        ldd     CursorKeys
        bra     ReadSecondEdges
ReadSecondSharedKeys:
        lda     CursorKeys
        jsr     SharedDrivingKeys
        bra     ReadSecondEdges
ReadSecondInactive:
        ldd     #0
ReadSecondEdges:
        std     Input_Read
        eora    PlayerTwoHeld
        eorb    PlayerTwoHeld+1
        anda    Dpad_Read
        andb    Action_Read
        std     PlayerTwoPress
        ldd     Input_Read
        std     PlayerTwoHeld

        lda     GameState
        beq     RouteSoloInput
        tst     AttractMode
        bne     RouteAttractInput
        lda     ControlMode
        beq     RouteSoloInput
        cmpa    #MODE_KEYBOARD
        beq     RouteSharedKeyboard
        ldd     JoyOne
        bra     RouteInputDone
RouteSharedKeyboard:
        lda     LetterKeys
        jsr     SharedDrivingKeys
        bra     RouteInputDone

; Up is the accelerator for each half of the shared keyboard.
SharedDrivingKeys:
        tfr     a,b
        anda    #DPAD_LEFT_MASK+DPAD_RIGHT_MASK+DPAD_DOWN_MASK
        andb    #DPAD_UP_MASK
        rts

RouteAttractInput:
        ldd     JoyTwo
        ora     JoyOne
        orb     JoyOne+1
        bra     RouteKeyboardAliases
RouteSoloInput:
        ldd     JoyOne
RouteKeyboardAliases:
        ora     LetterKeys
        ora     CursorKeys
        orb     CursorKeys+1
RouteInputDone:
        std     Input_Read
        lda     #KEY_TRACK_SELECT_SELECTOR
        jsr     ReadKeyboardSelector
        bne     ComputeInputEdges
        lda     Action_Read
        ora     #ACTION_TRACK_SELECT_MASK
        sta     Action_Read
ComputeInputEdges:
        ldd     Input_Held
        eora    Dpad_Read
        eorb    Action_Read
        anda    Dpad_Read
        andb    Action_Read
        std     Input_Press

        ldd     Input_Read
        std     Input_Held
        rts

ReadDevices:
        lda     JOYPAD_DPAD_PORT
        coma
        tfr     a,b
        anda    #$0F
        sta     JoyOne
        lsrb
        lsrb
        lsrb
        lsrb
        stb     JoyTwo
        lda     JOYPAD_FIRE_PORT
        coma
        ldb     #0
        lsla
        rolb
        stb     JoyTwo+1
        ldb     #0
        lsla
        rolb
        stb     JoyOne+1

        ldx     #LetterSelectors
        jsr     ReadDirectionKeys
        stb     LetterKeys
        ldx     #CursorSelectors
        jsr     ReadDirectionKeys
        stb     CursorKeys
        clr     CursorKeys+1
        lda     #KEY_THROTTLE_SELECTOR
        jsr     ReadKeyboardSelector
        bne     ReadDevicesDone
        inc     CursorKeys+1
ReadDevicesDone:
        rts

; Read all four selectors even when another key is already held.
ReadDirectionKeys:
        clrb
        lda     #1
        pshs    a
ReadDirectionKey:
        lda     ,x+
        jsr     ReadKeyboardSelector
        bne     ReadDirectionKeyNext
        orb     ,s
ReadDirectionKeyNext:
        lsl     ,s
        lda     ,s
        cmpa    #16
        blo     ReadDirectionKey
        leas    1,s
        rts

LetterSelectors:
        fcb     KEY_UP_SELECTOR,KEY_DOWN_SELECTOR,KEY_LEFT_SELECTOR,KEY_RIGHT_SELECTOR
CursorSelectors:
        fcb     KEY_CURSOR_UP_SELECTOR,KEY_CURSOR_DOWN_SELECTOR,KEY_CURSOR_LEFT_SELECTOR,KEY_CURSOR_RIGHT_SELECTOR
JoyOne:
        fdb     0
JoyTwo:
        fdb     0
LetterKeys:
        fcb     0
CursorKeys:
        fdb     0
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
PlayerTwoHeld:
        fdb     0
PlayerTwoPress:
        fdb     0
