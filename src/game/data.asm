;==============================================================================
; Presentation, authored track, car art, and movement tables
;==============================================================================

TitleText:
        fcc     "SUPER SPRINT"
        fcb     0
; Bespoke two-cell title badge: a compact lower-case "v" followed by "1".
TitleVersionSprite:
        fcb     $00,$00,$42,$42,$42,$24,$18,$00
        fcb     $00,$18,$38,$18,$18,$18,$7E,$00
SubtitleText:
        fcc     "THOMSON MO5 GRAND PRIX"
        fcb     0
TitleFeatureText:
        fcc     "8 TRACKS - FOUR CARS - THREE LAPS"
        fcb     0
ModeNames:
        fdb     ModeSolo,ModeSticks,ModeMixed,ModeKeys
ModePlayerOneHelp:
        fdb     SoloHelp,StickOneHelp,StickOneHelp,LetterHelp
ModePlayerTwoHelp:
        fdb     EmptyHelp,StickTwoHelp,MixedKeyHelp,ArrowHelp
; Center within fixed-width fields so a mode change erases the previous text.
ModeSolo:
        fcc     "  LEFT/RIGHT - 1 PLAYER   "
        fcb     0
ModeSticks:
        fcc     " LEFT/RIGHT - 2 JOYSTICKS "
        fcb     0
ModeMixed:
        fcc     "LEFT/RIGHT - JOY AND KEYS "
        fcb     0
ModeKeys:
        fcc     " LEFT/RIGHT - 2 KEY SETS  "
        fcb     0
SoloHelp:
        fcc     "P1 JOY OR KEYS - SPACE/FIRE GAS "
        fcb     0
StickOneHelp:
        fcc     "P1 JOY 1 - FIRE GAS  DOWN BRAKE "
        fcb     0
LetterHelp:
        fcc     "  P1 Q/D STEER  Z GAS  S BRAKE  "
        fcb     0
EmptyHelp:
        fcc     "                                "
        fcb     0
StickTwoHelp:
        fcc     "P2 JOY 2 - FIRE GAS  DOWN BRAKE "
        fcb     0
MixedKeyHelp:
        fcc     "P2 ARROWS STEER/BRAKE  SPACE GAS"
        fcb     0
ArrowHelp:
        fcc     " P2 ARROWS - UP GAS  DOWN BRAKE "
        fcb     0
StartText:
        fcc     "SPACE/FIRE TO CHOOSE"
        fcb     0
TwoPlayerResults:
        fcc     "P1 POS 1 P2 POS 2             GAS SELECT"
        fcb     0
TrackSelectTitleText:
        fcc     "CHOOSE GRAND PRIX"
        fcb     0
TrackSelectCurrentBlankText:
        fcc     "          "
        fcb     0
LapRecordText:
        fcc     "BEST --:--"
        fcb     0
TrackSelectHelpText:
        fcc     "LEFT/RIGHT ROTATE  GAS START  T MODES"
        fcb     0
TrackSelectLabel1:
        fcc     "MONZA"
        fcb     0
TrackSelectLabel2:
        fcc     "MONACO"
        fcb     0
TrackSelectLabel3:
        fcc     "SUZUKA"
        fcb     0
TrackSelectLabel4:
        fcc     "SPA"
        fcb     0
TrackSelectLabel5:
        fcc     "IMOLA"
        fcb     0
TrackSelectLabel6:
        fcc     "INTERLAGOS"
        fcb     0
TrackSelectLabel7:
        fcc     "SINGAPORE"
        fcb     0
TrackSelectLabel8:
        fcc     "ZANDVOORT"
        fcb     0
TrackSelectLabelPointers:
        fdb     TrackSelectLabel1,TrackSelectLabel2,TrackSelectLabel3,TrackSelectLabel4
        fdb     TrackSelectLabel5,TrackSelectLabel6,TrackSelectLabel7,TrackSelectLabel8
TrackSelectMiniColumns:
        fcb     0,15,30,0,30,0,15,30
TrackSelectMiniRows:
        fcb     2,2,2,10,10,18,18,18
TrackSelectLabelColumns:
        fcb     2,17,32,3,32,0,15,30
TrackSelectLabelRows:
        fcb     1,1,1,9,9,17,17,17
TrackSelectCurrentColumns:
        fcb     17,17,17,18,17,15,15,15
TrackSelectHeadings:
        fcb     10,12,14,8,0,6,4,2
; Selector boxes form a clockwise ring around the centre car:
; TL, T, TR, R, BR, B, BL, L.
TrackSelectClockwise:
        fcb     1,2,4,0,7,3,5,6
TrackSelectCounterClockwise:
        fcb     3,0,1,5,2,6,7,4
DoubleBitNibbles:
        fcb     $00,$03,$0C,$0F,$30,$33,$3C,$3F
        fcb     $C0,$C3,$CC,$CF,$F0,$F3,$FC,$FF
; The two HUD strings are rewritten in place before being drawn.
SoloHudLabels:
        fcc     "POS 1-SPEED 0"
TwoPlayerHudLabels:
        fcc     "P1: 1   P2: 2"
RaceHudText:
        fcc     "             POS 1-SPEED 0      TIME 90 "
        fcb     0
RaceFieldText:
        fcc     "               1  1  1  1               "
        fcb     0

StatusReadyText:
        fcc     "GET READY - THREE LAPS - BEAT THE DRONES"
        fcb     0
StatusThreeText:
        fcc     "                   3                    "
        fcb     0
StatusTwoText:
        fcc     "                   2                    "
        fcb     0
StatusOneText:
        fcc     "                   1                    "
        fcb     0
StatusGoText:
        fcc     "                GO GO GO                "
        fcb     0
StatusRaceBlankText:
        fcc     "                                        "
        fcb     0
StatusWrongDirectionText:
        fcc     "WRONG DIRECTION - CHECKPOINT MISSED     "
        fcb     0
MultiplayerWarningTexts:
        fdb     StatusRaceBlankText,P1WrongDirection,P2WrongDirection,BothWrongDirection
P1WrongDirection:
        fcc     "P1 WRONG DIRECTION                      "
        fcb     0
P2WrongDirection:
        fcc     "P2 WRONG DIRECTION                      "
        fcb     0
BothWrongDirection:
        fcc     "P1 AND P2 WRONG DIRECTION               "
        fcb     0
StatusAttractText:
        fcc     "    DEMO MODE - ALL CARS AUTO DRIVE     "
        fcb     0
StatusResultsText:
        fcc     "RACE OVER POS 1              FIRE SELECT"
        fcb     0

; Cell graphics. A zero bitmap selects the background nibble of the attribute.
CellBlank:
        fcb     $00,$00,$00,$00,$00,$00,$00,$00
CellGrassA:
        fcb     $00,$10,$00,$00,$00,$00,$00,$00
CellGrassB:
        fcb     $00,$00,$00,$20,$00,$00,$00,$00
CellGrassC:
        fcb     $00,$00,$00,$00,$00,$00,$40,$00
CellGrassD:
        fcb     $00,$00,$00,$00,$00,$00,$00,$04
GrassPatternPointers:
        fdb     CellGrassA,CellGrassB,CellGrassC,CellGrassD
CellChecker:
        fcb     $AA,$55,$AA,$55,$AA,$55,$AA,$55
CellFinish:
        fcb     $CC,$33,$CC,$33,$CC,$33,$CC,$33
CellArrowRight:
        fcb     $00,$08,$0C,$FE,$FE,$0C,$08,$00
CellArrowLeft:
        fcb     $00,$10,$30,$7F,$7F,$30,$10,$00
CurbTop:
        fcb     $AA,$55,$00,$00,$00,$00,$00,$00
CurbBottom:
        fcb     $00,$00,$00,$00,$00,$00,$AA,$55
CurbLeft:
        fcb     $80,$40,$80,$40,$80,$40,$80,$40
CurbRight:
        fcb     $01,$02,$01,$02,$01,$02,$01,$02
CellRampEast:
        fcb     $00,$80,$C0,$E0,$F0,$F8,$FC,$FE
CellRampWest:
        fcb     $00,$01,$03,$07,$0F,$1F,$3F,$7F
CellRampNorth:
        fcb     $00,$18,$3C,$7E,$FF,$FF,$FF,$FF
CellRampSouth:
        fcb     $FF,$FF,$FF,$FF,$7E,$3C,$18,$00
CellOil:
        fcb     $00,$18,$3C,$7E,$7F,$3E,$1C,$00

; Four quadrants form each 16x16 lamp in the centred start-signal overlay.
CellStartLightTopLeft:
        fcb     $07,$1F,$3F,$7F,$7F,$FF,$FF,$FF
CellStartLightTopRight:
        fcb     $E0,$F8,$FC,$FE,$FE,$FF,$FF,$FF
CellStartLightBottomLeft:
        fcb     $FF,$FF,$FF,$7F,$7F,$3F,$1F,$07
CellStartLightBottomRight:
        fcb     $FF,$FF,$FF,$FE,$FE,$FC,$F8,$E0

; Four mirrored corner sprites round the start-signal housing into the track.
StartSignalCornerTopLeftSprite:
        fcb     $07,$1F,$3F,$7F,$7F,$FF,$FF,$FF
StartSignalCornerTopRightSprite:
        fcb     $E0,$F8,$FC,$FE,$FE,$FF,$FF,$FF
StartSignalCornerBottomLeftSprite:
        fcb     $FF,$FF,$FF,$7F,$7F,$3F,$1F,$07
StartSignalCornerBottomRightSprite:
        fcb     $FF,$FF,$FF,$FE,$FE,$FC,$F8,$E0

; A compact oval takes the full 320x176 playfield while leaving a broad green
; infield. '#' is road and '.' is grass. Curbs are derived from blocked
; neighbours at load time, keeping collision and presentation in agreement.
Circuit1TrackBits:
        fcb     %00000000,%00000000,%00000000,%00000000,%00000000
        fcb     %00000000,%00000011,%11111111,%11000000,%00000000
        fcb     %00000000,%00111111,%11111111,%11111100,%00000000
        fcb     %00000000,%11111111,%11111111,%11111111,%00000000
        fcb     %00000011,%11111111,%11111111,%11111111,%11000000
        fcb     %00000111,%11111111,%11111111,%11111111,%11100000
        fcb     %00011111,%11111110,%00000000,%01111111,%11111000
        fcb     %00011111,%11100000,%00000000,%00000111,%11111000
        fcb     %00111111,%10000000,%00000000,%00000001,%11111100
        fcb     %00111111,%00000000,%00000000,%00000000,%11111100
        fcb     %00111111,%00000000,%00000000,%00000000,%11111100
        fcb     %00111111,%00000000,%00000000,%00000000,%11111100
        fcb     %00111111,%00000000,%00000000,%00000000,%11111100
        fcb     %00111111,%10000000,%00000000,%00000001,%11111100
        fcb     %00011111,%11100000,%00000000,%00000111,%11111000
        fcb     %00011111,%11111110,%00000000,%01111111,%11111000
        fcb     %00000111,%11111111,%11111111,%11111111,%11100000
        fcb     %00000011,%11111111,%11111111,%11111111,%11000000
        fcb     %00000000,%11111111,%11111111,%11111111,%00000000
        fcb     %00000000,%00111111,%11111111,%11111100,%00000000
        fcb     %00000000,%00000011,%11111111,%11000000,%00000000
        fcb     %00000000,%00000000,%00000000,%00000000,%00000000

; Circuits two through six are 40x22 road ribbons derived from the supplied
; silhouettes. Every road bounding box is centred in the green playfield to
; the nearest full cell; an odd-sized bound necessarily lands half a cell from
; exact centre. Grass islands and intrusions enforce each route. Monaco's
; compact upper-right island separates the outward and return lanes.
Circuit2TrackBits:
        fcb     %00000000,%00000000,%00000000,%00000000,%00000000
        fcb     %00000000,%00000000,%00000000,%11111111,%11110000
        fcb     %00000000,%00000000,%01111111,%11111111,%11111000
        fcb     %00000000,%00001111,%11111111,%11111111,%11111000
        fcb     %00000000,%00111111,%11111111,%11110000,%11111000
        fcb     %00000000,%11111111,%11111111,%11110000,%11111000
        fcb     %00000001,%11111111,%11111111,%11111111,%11111000
        fcb     %00000011,%11111000,%01111111,%11111111,%11110000
        fcb     %00000111,%11100000,%11111110,%00000111,%11100000
        fcb     %00000111,%11000001,%11111011,%11110001,%11000000
        fcb     %00001111,%10000001,%11111111,%11111111,%00000000
        fcb     %00001111,%00000000,%11111111,%11111111,%11000000
        fcb     %00001111,%00000000,%01111111,%11111111,%11100000
        fcb     %00001111,%00000000,%00011110,%00001111,%11110000
        fcb     %00001111,%00000000,%00000000,%00000001,%11110000
        fcb     %00001111,%10000000,%00000000,%00000001,%11110000
        fcb     %00000111,%11000000,%00000000,%00000111,%11100000
        fcb     %00000111,%11111111,%00000001,%11111111,%11100000
        fcb     %00000011,%11111111,%11111111,%11111111,%11000000
        fcb     %00000001,%11111111,%11111111,%11111111,%00000000
        fcb     %00000000,%01111111,%11111111,%11111100,%00000000
        fcb     %00000000,%00000001,%11111111,%10000000,%00000000

Circuit3TrackBits:
        fcb     %00000000,%00000000,%00000000,%00000000,%00000000
        fcb     %00000001,%10000000,%00000000,%00111110,%00000000
        fcb     %00000011,%11000000,%00000001,%11111111,%11000000
        fcb     %00000111,%11100000,%00000011,%11111111,%11100000
        fcb     %00000111,%11100000,%00000011,%11111111,%11110000
        fcb     %00001111,%11111000,%00000111,%11000011,%11110000
        fcb     %00001111,%11111110,%00000111,%10000000,%11111000
        fcb     %00001111,%01111111,%10000111,%10000000,%11111000
        fcb     %00001111,%00111111,%11000111,%10000000,%01111000
        fcb     %00011111,%00001111,%11100111,%10000000,%01111000
        fcb     %00011110,%00000111,%11110111,%10000000,%01111000
        fcb     %00011110,%00000001,%11111111,%10000000,%01111000
        fcb     %00011110,%00000000,%01111111,%10000000,%01111000
        fcb     %00011110,%00000000,%00111111,%10000000,%11111000
        fcb     %00001111,%00000000,%00011111,%11000000,%11111000
        fcb     %00001111,%00000000,%00001111,%11000001,%11110000
        fcb     %00001111,%10000000,%00000111,%11000111,%11110000
        fcb     %00000111,%11111111,%11111111,%11111111,%11100000
        fcb     %00000111,%11111111,%11111111,%11111111,%11000000
        fcb     %00000011,%11111111,%11111111,%11111111,%10000000
        fcb     %00000001,%11111111,%11111111,%11111110,%00000000
        fcb     %00000000,%00000000,%00000000,%00000000,%00000000

Circuit4TrackBits:
        fcb     %00000000,%00000000,%00000000,%00000000,%00000000
        fcb     %00000000,%01111111,%11111111,%11111111,%11000000
        fcb     %00000011,%11111111,%11111111,%11111111,%11100000
        fcb     %00000111,%11111111,%11111111,%11111111,%11110000
        fcb     %00001111,%11111111,%11111111,%11111111,%11110000
        fcb     %00001111,%10000011,%11110000,%00000000,%11111000
        fcb     %00011111,%00000111,%11111100,%00000000,%01111000
        fcb     %00011111,%00000111,%11111111,%00000000,%01111000
        fcb     %00011110,%00001111,%11111111,%10000000,%01111000
        fcb     %00011110,%00001111,%00011111,%11000000,%01111000
        fcb     %00011110,%00001111,%00000111,%11100000,%01111000
        fcb     %00011110,%00001111,%00000011,%11111000,%01111000
        fcb     %00011110,%00001111,%00000001,%11111110,%01111000
        fcb     %00011110,%00001111,%00000000,%01111111,%11111000
        fcb     %00011110,%00001111,%00000000,%00111111,%11110000
        fcb     %00011111,%00001111,%00000000,%00001111,%11110000
        fcb     %00001111,%00001111,%00000000,%00000011,%11100000
        fcb     %00001111,%11111111,%00000000,%00000001,%11100000
        fcb     %00000111,%11111111,%00000000,%00000000,%11000000
        fcb     %00000111,%11111111,%00000000,%00000000,%00000000
        fcb     %00000011,%11111110,%00000000,%00000000,%00000000
        fcb     %00000000,%00000000,%00000000,%00000000,%00000000

Circuit5TrackBits:
        fcb     %00000000,%00000000,%00000000,%00000000,%00000000
        fcb     %00000000,%11111111,%11111111,%11111100,%00000000
        fcb     %00000111,%11111111,%11111111,%11111111,%11000000
        fcb     %00001111,%11111111,%11111111,%11111111,%11100000
        fcb     %00001111,%11111111,%11111111,%11111111,%11110000
        fcb     %00011111,%10000000,%00000000,%00000011,%11110000
        fcb     %00011110,%00000000,%00000000,%00000000,%11111000
        fcb     %00011111,%10000011,%11111111,%00000000,%11111000
        fcb     %00011111,%11111111,%11111111,%11000000,%01111000
        fcb     %00001111,%11111111,%11111111,%11100000,%01111000
        fcb     %00000111,%11111111,%11111111,%11110000,%01111000
        fcb     %00000000,%11111100,%00001111,%11110000,%01111000
        fcb     %00000000,%00001111,%11111111,%11100000,%01111000
        fcb     %00000000,%00011111,%11111111,%11000000,%11111000
        fcb     %00000000,%00111111,%11111111,%00000000,%11111000
        fcb     %00000000,%01111111,%11111000,%00000001,%11110000
        fcb     %00000000,%01111000,%00000000,%00000111,%11110000
        fcb     %00000000,%01111111,%11111111,%11111111,%11100000
        fcb     %00000000,%01111111,%11111111,%11111111,%11000000
        fcb     %00000000,%01111111,%11111111,%11111111,%00000000
        fcb     %00000000,%00111111,%11111111,%11111100,%00000000
        fcb     %00000000,%00000000,%00000000,%00000000,%00000000

Circuit6TrackBits:
        fcb     %00000000,%00000000,%00000000,%00000000,%00000000
        fcb     %00000011,%10000000,%00000000,%01111111,%00000000
        fcb     %00000111,%11110000,%00000000,%11111111,%10000000
        fcb     %00000111,%11111110,%00000000,%11111111,%11100000
        fcb     %00001111,%11111111,%00000001,%11111111,%11110000
        fcb     %00011111,%00111111,%00000011,%11000111,%11111000
        fcb     %00011111,%00000111,%00000011,%11000000,%11111000
        fcb     %00011111,%00000111,%10000111,%10000000,%11111000
        fcb     %00011110,%00000111,%11111111,%00000000,%01111000
        fcb     %00111110,%00000011,%11111111,%00000000,%01111100
        fcb     %00111110,%00000001,%11111110,%00000000,%01111100
        fcb     %00111110,%00000000,%11111000,%00000000,%01111100
        fcb     %00111110,%00000000,%00000000,%00000000,%01111100
        fcb     %00011110,%00000000,%00111110,%00000000,%01111000
        fcb     %00011111,%00000000,%01111111,%10000000,%11111000
        fcb     %00011111,%00000001,%11111111,%11100000,%11111000
        fcb     %00011111,%00000011,%11111111,%11110000,%11111000
        fcb     %00001111,%11111111,%11000001,%11111111,%11110000
        fcb     %00000111,%11111111,%11000001,%11111111,%11100000
        fcb     %00000111,%11111111,%10000000,%01111111,%11100000
        fcb     %00000011,%11111110,%00000000,%00011111,%11000000
        fcb     %00000001,%11111100,%00000000,%00001111,%10000000

; Circuit seven uses a vertical ramp jump across its horizontal road. Both
; routes remain visible in the common map; feature collision requires the
; north/south route to be airborne through the crossing.
Circuit7TrackBits:
        fcb     %00000000,%00000000,%00000000,%00000000,%00000000
        fcb     %00000000,%00000000,%00000000,%01111111,%10000000
        fcb     %00000000,%00000000,%00000111,%11111111,%11111000
        fcb     %00000000,%00000000,%00001111,%11111111,%11111000
        fcb     %00000000,%00000000,%00011111,%11111111,%11111100
        fcb     %00000000,%00000000,%00111111,%11110000,%11111110
        fcb     %00000000,%00000000,%00111111,%00000000,%00111110
        fcb     %00000000,%00000000,%00111110,%00000000,%00011110
        fcb     %00000000,%00000000,%00111100,%00000000,%01111110
        fcb     %00000011,%11111111,%11111111,%11111111,%11111100
        fcb     %00001111,%11111111,%11111111,%11111111,%11111100
        fcb     %00111111,%11111111,%11111111,%11111111,%11111100
        fcb     %00111111,%11111111,%11111111,%11111111,%11100000
        fcb     %00111111,%00000000,%00111100,%00000000,%00000000
        fcb     %01111100,%00000000,%01111100,%00000000,%00000000
        fcb     %01111100,%00000000,%01111100,%00000000,%00000000
        fcb     %01111100,%00000000,%11111000,%00000000,%00000000
        fcb     %01111110,%00000111,%11111000,%00000000,%00000000
        fcb     %01111111,%11111111,%11110000,%00000000,%00000000
        fcb     %00111111,%11111111,%11110000,%00000000,%00000000
        fcb     %00011111,%11111111,%10000000,%00000000,%00000000
        fcb     %00001111,%11111100,%00000000,%00000000,%00000000

; Circuit eight follows the supplied ramp reference. The two-cell break in the
; upper connector is deliberately blocked and must be cleared in the air.
Circuit8TrackBits:
        fcb     %00000000,%00000000,%00000000,%00000000,%00000000
        fcb     %00000000,%11111111,%00000000,%00000000,%00000000
        fcb     %00001111,%11111111,%11110000,%00000000,%00000000
        fcb     %00001111,%11111111,%11110000,%00000000,%00000000
        fcb     %00011111,%11111111,%11110000,%00000000,%00000000
        fcb     %00011111,%10000111,%11110000,%00000000,%00000000
        fcb     %00111110,%00000000,%11111000,%00000000,%00000000
        fcb     %00111110,%00000000,%11111100,%11111111,%11000000
        fcb     %00111100,%00000000,%11111100,%11111111,%11110000
        fcb     %00111100,%00000000,%01111100,%11111111,%11111100
        fcb     %00111100,%00000000,%00111100,%11111111,%11111100
        fcb     %00111100,%00000000,%00000000,%00000000,%11111100
        fcb     %00111100,%00000000,%00000000,%00000000,%00111110
        fcb     %00111100,%00000000,%00000000,%00000000,%00011110
        fcb     %00111100,%00000000,%00000000,%00000000,%00111110
        fcb     %00111110,%00000000,%00000000,%00000000,%00111110
        fcb     %00111111,%00000000,%00000000,%00000000,%01111100
        fcb     %00011111,%11111111,%11000000,%00000011,%11111100
        fcb     %00001111,%11111111,%11111111,%11111111,%11111000
        fcb     %00000111,%11111111,%11111111,%11111111,%11111000
        fcb     %00000111,%11111111,%11111111,%11111111,%11000000
        fcb     %00000000,%01111111,%11111111,%11111110,%00000000

CircuitTrackPointers:
        fdb     Circuit1TrackBits,Circuit2TrackBits,Circuit3TrackBits,Circuit4TrackBits
        fdb     Circuit5TrackBits,Circuit6TrackBits,Circuit7TrackBits,Circuit8TrackBits

; MO5 colour attributes store foreground in the high nibble and background in
; the low nibble. Each circuit entry is grass texture, road, curb, then line.
; Monza retains the original scheme; Singapore deliberately uses blue asphalt
; and a dark verge, while Zandvoort uses the hardware's sand colour.
CircuitPalettes:
        fcb     $8A,$08,$E8,$78         ; Monza: classic green and grey
        fcb     $4C,$08,$F8,$78         ; Monaco: harbour blue and orange
        fcb     $D9,$04,$B4,$74         ; Suzuka: cherry blossom, blue road, cream curbs
        fcb     $A2,$08,$E8,$78         ; Spa: deep forest green
        fcb     $BF,$80,$B0,$70         ; Imola: terracotta, black asphalt, cream curbs
        fcb     $6E,$08,$48,$38         ; Interlagos: lagoon aqua, blue curbs, yellow markings
        fcb     $C0,$04,$E4,$74         ; Singapore: night blue
        fcb     $8B,$08,$F8,$78         ; Zandvoort: sand and orange

; A set collision bit is drivable.
TrackCollisionTiles:
        fcb     $00,$00,$00,$00,$00,$00,$00,$00
        fcb     $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
        fcb     $03,$07,$0F,$1F,$3F,$7F,$FF,$FF
        fcb     $C0,$E0,$F0,$F8,$FC,$FE,$FF,$FF
PixelBitMasks:
        fcb     $80,$40,$20,$10,$08,$04,$02,$01
SurfaceWideMasks:
        fcb     $C0,$60,$30,$18,$0C,$06,$03,$01

; Track-local offsets place feedback just behind the car for all 16 headings.
; Adding them to the car's (3,3) centre keeps every result inside 320x176.
SurfaceRearOffsetX:
        fcb     -3,-3,-2,-1,0,1,2,3,3,3,2,1,0,-1,-2,-3
SurfaceRearOffsetY:
        fcb     0,-1,-2,-3,-3,-3,-2,-1,0,1,2,3,3,3,2,1

; Four title racers occupy the first two rows. Each row updates on alternate
; video frames, so these doubled steps retain the original on-screen pace.
TitleCarStartX:
        fdb     312*8,232*8,152*8,72*8
TitleCarRows:
        fcb     0,1,0,1
TitleCarInitialSpeeds:
        fcb     16,24,32,40

; Starting grids, in 1/8-pixel fixed point. Every circuit keeps Monza's stagger
; and line clearance while both axes follow its centred lower straight.
Circuit1CarStartX:
        fdb     124*8,144*8,144*8,124*8
Circuit2CarStartX:
        fdb     123*8,143*8,143*8,123*8
Circuit3CarStartX:
        fdb     179*8,199*8,199*8,179*8
Circuit4CarStartX:
        fdb     59*8,79*8,79*8,59*8
Circuit5CarStartX:
        fdb     171*8,191*8,191*8,171*8
Circuit6CarStartX:
        fdb     67*8,87*8,87*8,67*8
Circuit7CarStartX:
        fdb     76*8,96*8,96*8,76*8
Circuit8CarStartX:
        fdb     125*8,145*8,145*8,125*8
CircuitCarStartXPointers:
        fdb     Circuit1CarStartX,Circuit2CarStartX,Circuit3CarStartX,Circuit4CarStartX
        fdb     Circuit5CarStartX,Circuit6CarStartX,Circuit7CarStartX,Circuit8CarStartX
Circuit1CarStartY:
        fdb     148*8,138*8,148*8,138*8
CircuitShiftedCarStartY:
        fdb     156*8,146*8,156*8,146*8
CircuitCarStartYPointers:
        fdb     Circuit1CarStartY,CircuitShiftedCarStartY,CircuitShiftedCarStartY
        fdb     CircuitShiftedCarStartY,CircuitShiftedCarStartY,CircuitShiftedCarStartY
        fdb     CircuitShiftedCarStartY,CircuitShiftedCarStartY
CarStartHeading:
        fcb     0,0,0,0
CarColors:
        fcb     COLOR_PLAYER_ONE,COLOR_PLAYER_TWO
        fcb     COLOR_PLAYER_THREE,COLOR_DRONE
CarCruiseSpeed:
        fcb     0,48,44,52

; Eight broad-road candidates per circuit. Consecutive entries, including the
; wraparound pair, are at least OBSTACLE_MIN_MANHATTAN_DISTANCE cells apart.
; A randomized start therefore selects two distinct, well-separated spills.
Circuit1ObstacleCandidateX:
        fcb     33,23,6,28,4,18,34,13
Circuit1ObstacleCandidateY:
        fcb     11,4,9,5,11,4,9,5
Circuit2ObstacleCandidateX:
        fcb     29,15,24,33,19,15,24,7
Circuit2ObstacleCandidateY:
        fcb     12,5,11,4,8,19,6,9
Circuit3ObstacleCandidateX:
        fcb     33,23,34,11,33,16,6,23
Circuit3ObstacleCandidateY:
        fcb     15,4,9,7,4,9,15,9
Circuit4ObstacleCandidateX:
        fcb     13,25,15,34,20,34,14,30
Circuit4ObstacleCandidateY:
        fcb     15,11,2,14,7,9,8,3
Circuit5ObstacleCandidateX:
        fcb     33,22,34,9,33,18,10,22
Circuit5ObstacleCandidateY:
        fcb     15,3,9,9,4,13,2,8
Circuit6ObstacleCandidateX:
        fcb     6,14,30,17,34,10,33,24
Circuit6ObstacleCandidateY:
        fcb     15,6,4,10,7,3,15,5
Circuit7ObstacleCandidateX:
        fcb     14,25,9,33,24,37,20,34
Circuit7ObstacleCandidateY:
        fcb     11,4,10,3,11,6,5,10
Circuit8ObstacleCandidateX:
        fcb     28,14,4,18,34,9,31,5
Circuit8ObstacleCandidateY:
        fcb     9,4,11,3,10,3,9,6
CircuitObstacleCandidateXPointers:
        fdb     Circuit1ObstacleCandidateX,Circuit2ObstacleCandidateX
        fdb     Circuit3ObstacleCandidateX,Circuit4ObstacleCandidateX
        fdb     Circuit5ObstacleCandidateX,Circuit6ObstacleCandidateX
        fdb     Circuit7ObstacleCandidateX,Circuit8ObstacleCandidateX
CircuitObstacleCandidateYPointers:
        fdb     Circuit1ObstacleCandidateY,Circuit2ObstacleCandidateY
        fdb     Circuit3ObstacleCandidateY,Circuit4ObstacleCandidateY
        fdb     Circuit5ObstacleCandidateY,Circuit6ObstacleCandidateY
        fdb     Circuit7ObstacleCandidateY,Circuit8ObstacleCandidateY

; Reducing the nonzero 255-state LFSR modulo three makes these combinations
; exactly uniform over its complete period.
ObstacleTypesByCombination:
        fcb     OBSTACLE_TYPE_OIL,OBSTACLE_TYPE_OIL
        fcb     OBSTACLE_TYPE_WATER,OBSTACLE_TYPE_WATER
        fcb     OBSTACLE_TYPE_OIL,OBSTACLE_TYPE_WATER

; Ordered targets trace a safe racing line for each circuit. The last target
; shares the finish line's X coordinate so wrapping to target zero is also the
; visible completed-lap event. The twin-lobes circuit uses 32 points to
; negotiate its four narrow diagonal connectors; the other circuits use 16.
Circuit1AiWaypointX:
        fdb     220,250,260,270,270,260,250,160
        fdb     70,50,34,26,26,34,60,160
Circuit1AiWaypointY:
        fcb     140,136,120,100,80,52,34,34
        fcb     34,42,52,70,90,116,136,140
Circuit1AiWaypointSpeed:
        fcb     50,42,36,34,34,36,40,50
        fcb     50,36,34,34,34,36,42,50

Circuit2AiWaypointX:
        fdb     220,260,268,196,156,132,188,260
        fdb     276,220,108,68,44,44,84,152
Circuit2AiWaypointY:
        fcb     148,132,108,84,92,76,44,60
        fcb     20,20,36,52,84,116,148,156
Circuit2AiWaypointSpeed:
        fcb     46,34,30,38,34,30,34,30
        fcb     30,46,46,38,38,34,38,46

Circuit3AiWaypointX:
        fdb     260,276,276,260,220,188,180,188
        fdb     132,76,60,44,36,60,84,208
Circuit3AiWaypointY:
        fcb     132,100,60,28,20,28,92,124
        fcb     76,44,20,52,92,148,148,148
Circuit3AiWaypointSpeed:
        fcb     38,38,38,34,38,30,38,30
        fcb     46,38,30,46,38,30,46,38

Circuit4AiWaypointX:
        fdb     108,108,124,164,204,244,260,276
        fdb     276,260,84,52,36,36,52,88
Circuit4AiWaypointY:
        fcb     148,68,44,60,92,116,132,92
        fcb     44,20,20,28,60,108,148,148
Circuit4AiWaypointSpeed:
        fcb     30,38,30,46,46,46,30,38
        fcb     38,34,46,34,38,38,30,46

Circuit5AiWaypointX:
        fdb     260,276,276,260,212,84,44,44
        fdb     84,180,204,180,100,84,84,200
Circuit5AiWaypointY:
        fcb     132,100,60,28,20,20,28,68
        fcb     76,68,84,100,108,124,148,148
Circuit5AiWaypointSpeed:
        fcb     34,38,38,34,46,46,30,30
        fcb     46,38,30,38,38,34,30,38

Circuit6AiWaypointX:
        fdb     108,116,124,140,164,180,192,208
        fdb     212,260,264,276,272,264,244,212
        fdb     188,176,156,132,116,108,92,68
        fdb     48,36,36,36,44,53,52,96
Circuit6AiWaypointY:
        fcb     144,136,128,120,116,120,132,136
        fcb     144,148,132,108,52,32,32,20
        fcb     36,60,72,76,64,40,24,20
        fcb     32,56,84,116,136,136,148,148
Circuit6AiWaypointSpeed:
        fcb     30,30,34,38,30,30,34,38
        fcb     38,34,38,38,34,30,34,38
        fcb     30,34,34,30,30,30,34,38
        fcb     34,38,38,38,34,38,38,34

Circuit7AiWaypointX:
        fdb     120,152,160,160,208,272,296,280
        fdb     160,112,56,32,32,48,96,112
Circuit7AiWaypointY:
        fcb     144,128,64,40,24,24,56,88
        fcb     88,88,96,96,128,160,160,144
Circuit7AiWaypointSpeed:
        fcb     46,38,38,36,42,46,34,34
        fcb     44,38,40,34,34,40,46,46

Circuit8AiWaypointX:
        fdb     232,280,296,288,256,224,160,144
        fdb     120,40,32,32,48,88,128,168
Circuit8AiWaypointY:
        fcb     160,144,112,88,72,72,72,48
        fcb     24,24,64,120,152,160,160,160
Circuit8AiWaypointSpeed:
        fcb     46,38,34,38,50,50,48,38
        fcb     42,46,34,38,38,42,48,48

CircuitAiWaypointXPointers:
        fdb     Circuit1AiWaypointX,Circuit2AiWaypointX,Circuit3AiWaypointX,Circuit4AiWaypointX
        fdb     Circuit5AiWaypointX,Circuit6AiWaypointX,Circuit7AiWaypointX,Circuit8AiWaypointX
CircuitAiWaypointYPointers:
        fdb     Circuit1AiWaypointY,Circuit2AiWaypointY,Circuit3AiWaypointY,Circuit4AiWaypointY
        fdb     Circuit5AiWaypointY,Circuit6AiWaypointY,Circuit7AiWaypointY,Circuit8AiWaypointY
CircuitAiWaypointSpeedPointers:
        fdb     Circuit1AiWaypointSpeed
        fdb     Circuit2AiWaypointSpeed
        fdb     Circuit3AiWaypointSpeed
        fdb     Circuit4AiWaypointSpeed
        fdb     Circuit5AiWaypointSpeed
        fdb     Circuit6AiWaypointSpeed
        fdb     Circuit7AiWaypointSpeed
        fdb     Circuit8AiWaypointSpeed

; Eight ordered gates follow each circuit's enforced ribbon. Every final gate
; shares its rendered finish stripe's X coordinate.
; The denser sequence puts a missed-checkpoint sentinel shortly after every
; ambiguous merge instead of deferring the warning to the end of a long leg.
Circuit1PlayerGateX:
        fdb     220,270,260,160,80,26,34,160
Circuit1PlayerGateY:
        fcb     140,100,52,24,34,70,116,140
Circuit2PlayerGateX:
        fdb     260,196,132,175,260,108,44,152
Circuit2PlayerGateY:
        fcb     132,84,84,44,20,36,116,156
Circuit3PlayerGateX:
        fdb     276,260,188,156,100,44,60,208
Circuit3PlayerGateY:
        fcb     100,28,28,100,60,60,148,148
Circuit4PlayerGateX:
        fdb     108,132,220,276,260,52,36,88
Circuit4PlayerGateY:
        fcb     92,52,100,92,20,28,108,148
Circuit5PlayerGateX:
        fdb     276,260,84,44,184,132,84,200
Circuit5PlayerGateY:
        fcb     100,28,20,68,100,108,120,148
Circuit6PlayerGateX:
        fdb     156,208,276,212,132,68,36,96
Circuit6PlayerGateY:
        fcb     116,136,108,20,76,20,116,148
Circuit7PlayerGateX:
        fdb     160,160,272,280,112,32,48,112
Circuit7PlayerGateY:
        fcb     120,40,24,88,88,96,160,160
Circuit8PlayerGateX:
        fdb     280,288,224,144,40,32,88,168
Circuit8PlayerGateY:
        fcb     144,88,72,48,24,120,160,160

CircuitPlayerGateXPointers:
        fdb     Circuit1PlayerGateX,Circuit2PlayerGateX,Circuit3PlayerGateX,Circuit4PlayerGateX
        fdb     Circuit5PlayerGateX,Circuit6PlayerGateX,Circuit7PlayerGateX,Circuit8PlayerGateX
CircuitPlayerGateYPointers:
        fdb     Circuit1PlayerGateY,Circuit2PlayerGateY,Circuit3PlayerGateY,Circuit4PlayerGateY
        fdb     Circuit5PlayerGateY,Circuit6PlayerGateY,Circuit7PlayerGateY,Circuit8PlayerGateY

; Out-of-order gates are warnings, including numerically older ones reached by
; looping through an undivided branch. Monaco's legal upper return lane is the
; sole exception: after gate 4 it brushes the gate-3 rectangle a second time.
; 255 disables an exception for circuits whose gates are all unique cutsets.
CircuitPlayerRecrossExpectedGate:
        fcb     255,5,255,255,255,255,255,255
CircuitPlayerRecrossAllowedGate:
        fcb     255,3,255,255,255,255,255,255

; Helicopter landing positions sit on the same verified ribbon centreline.
Circuit1PlayerRecoveryX:
        fdb     220,270,260,160,80,26,34,160
Circuit1PlayerRecoveryY:
        fcb     140,100,52,24,34,70,116,140
Circuit2PlayerRecoveryX:
        fdb     260,196,132,175,260,108,44,152
Circuit2PlayerRecoveryY:
        fcb     132,84,84,44,20,36,116,156
Circuit3PlayerRecoveryX:
        fdb     276,260,188,156,100,44,60,208
Circuit3PlayerRecoveryY:
        fcb     100,28,28,100,60,60,148,148
Circuit4PlayerRecoveryX:
        fdb     108,132,220,276,260,52,36,88
Circuit4PlayerRecoveryY:
        fcb     92,52,100,92,20,28,108,148
Circuit5PlayerRecoveryX:
        fdb     276,260,84,44,184,132,84,200
Circuit5PlayerRecoveryY:
        fcb     100,28,20,68,100,108,120,148
Circuit6PlayerRecoveryX:
        fdb     156,208,276,212,132,68,36,96
Circuit6PlayerRecoveryY:
        fcb     116,136,108,20,76,20,116,148
Circuit7PlayerRecoveryX:
        fdb     160,160,272,280,112,32,48,112
Circuit7PlayerRecoveryY:
        fcb     120,40,24,88,88,96,160,160
Circuit8PlayerRecoveryX:
        fdb     280,288,224,144,40,32,88,168
Circuit8PlayerRecoveryY:
        fcb     144,88,72,48,24,120,160,160
; Each gate heading is both its required crossing direction and the direction
; restored after a helicopter landing at that gate.
Circuit1PlayerGateHeading:
        fcb     0,12,11,8,8,4,2,0
Circuit2PlayerGateHeading:
        fcb     13,8,14,2,8,7,2,0
Circuit3PlayerGateHeading:
        fcb     12,8,4,10,10,4,0,15
Circuit4PlayerGateHeading:
        fcb     12,2,2,12,8,5,3,0
Circuit5PlayerGateHeading:
        fcb     12,8,8,0,6,7,4,0
Circuit6PlayerGateHeading:
        fcb     0,3,12,6,10,6,3,15
Circuit7PlayerGateHeading:
        fcb     12,15,2,8,8,4,0,0
Circuit8PlayerGateHeading:
        fcb     13,9,8,10,4,3,0,0

CircuitPlayerRecoveryXPointers:
        fdb     Circuit1PlayerRecoveryX
        fdb     Circuit2PlayerRecoveryX
        fdb     Circuit3PlayerRecoveryX
        fdb     Circuit4PlayerRecoveryX
        fdb     Circuit5PlayerRecoveryX
        fdb     Circuit6PlayerRecoveryX
        fdb     Circuit7PlayerRecoveryX
        fdb     Circuit8PlayerRecoveryX
CircuitPlayerRecoveryYPointers:
        fdb     Circuit1PlayerRecoveryY
        fdb     Circuit2PlayerRecoveryY
        fdb     Circuit3PlayerRecoveryY
        fdb     Circuit4PlayerRecoveryY
        fdb     Circuit5PlayerRecoveryY
        fdb     Circuit6PlayerRecoveryY
        fdb     Circuit7PlayerRecoveryY
        fdb     Circuit8PlayerRecoveryY
CircuitPlayerGateHeadingPointers:
        fdb     Circuit1PlayerGateHeading
        fdb     Circuit2PlayerGateHeading
        fdb     Circuit3PlayerGateHeading
        fdb     Circuit4PlayerGateHeading
        fdb     Circuit5PlayerGateHeading
        fdb     Circuit6PlayerGateHeading
        fdb     Circuit7PlayerGateHeading
        fdb     Circuit8PlayerGateHeading

; Static racing guidance is data-driven so markings always land on the road.
CircuitFinishColumn:
        fcb     20,19,26,11,25,12,14,21
CircuitFinishTopRow:
        fcb     16,18,17,17,17,17,17,18
; Exclusive lower bounds extend every stripe through the last road cell so the
; checker pattern meets both curbs of the selected lower straight.
CircuitFinishBottomRow:
        fcb     21,22,21,21,21,22,21,22
CircuitArrow1Column:
        fcb     27,23,23,9,23,11,28,23
CircuitArrow1Row:
        fcb     16,19,19,19,19,19,11,19
CircuitArrow1Direction:
        fcb     TRACK_ARROW_RIGHT,TRACK_ARROW_RIGHT,TRACK_ARROW_RIGHT
        fcb     TRACK_ARROW_RIGHT,TRACK_ARROW_RIGHT,TRACK_ARROW_RIGHT
        fcb     TRACK_ARROW_LEFT,TRACK_ARROW_RIGHT
CircuitArrow2Column:
        fcb     12,19,27,19,19,28,10,29
CircuitArrow2Row:
        fcb     2,3,3,3,3,3,11,9
CircuitArrow2Direction:
        fcb     TRACK_ARROW_LEFT,TRACK_ARROW_LEFT,TRACK_ARROW_LEFT
        fcb     TRACK_ARROW_LEFT,TRACK_ARROW_LEFT,TRACK_ARROW_LEFT
        fcb     TRACK_ARROW_LEFT,TRACK_ARROW_LEFT
PlayerCheckpointProgress:
        fcb     1,2,3,4,5,6,7,0

; Inward heading selected from the blocked corners of an attempted footprint.
; Bits are top-left, top-right, bottom-left, and bottom-right. Opposite-corner
; and fully blocked patterns are resolved against the live heading in physics.
TrackImpactHeadingByCorners:
        fcb     $FF,2,6,4,14,0,$FF,2,10,$FF,8,6,12,14,10,$FF

; 8 speed bands x 16 headings. Values are signed 1/8-pixel deltas, scaled to
; 120% of the original shared driving pace for every player and drone car.
CarVelocityX:
        fcb     $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        fcb     $02,$02,$01,$01,$00,$FF,$FF,$FE,$FE,$FE,$FF,$FF,$00,$01,$01,$02
        fcb     $05,$05,$04,$02,$00,$FE,$FC,$FB,$FB,$FB,$FC,$FE,$00,$02,$04,$05
        fcb     $07,$07,$05,$02,$00,$FE,$FB,$F9,$F9,$F9,$FB,$FE,$00,$02,$05,$07
        fcb     $0A,$08,$07,$04,$00,$FC,$F9,$F8,$F6,$F8,$F9,$FC,$00,$04,$07,$08
        fcb     $0C,$0B,$08,$05,$00,$FB,$F8,$F5,$F4,$F5,$F8,$FB,$00,$05,$08,$0B
        fcb     $0E,$0D,$0A,$06,$00,$FA,$F6,$F3,$F2,$F3,$F6,$FA,$00,$06,$0A,$0D
        fcb     $12,$11,$0D,$07,$00,$F9,$F3,$EF,$EE,$EF,$F3,$F9,$00,$07,$0D,$11
CarVelocityY:
        fcb     $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        fcb     $00,$01,$01,$02,$02,$02,$01,$01,$00,$FF,$FF,$FE,$FE,$FE,$FF,$FF
        fcb     $00,$02,$04,$05,$05,$05,$04,$02,$00,$FE,$FC,$FB,$FB,$FB,$FC,$FE
        fcb     $00,$02,$05,$07,$07,$07,$05,$02,$00,$FE,$FB,$F9,$F9,$F9,$FB,$FE
        fcb     $00,$04,$07,$08,$0A,$08,$07,$04,$00,$FC,$F9,$F8,$F6,$F8,$F9,$FC
        fcb     $00,$05,$08,$0B,$0C,$0B,$08,$05,$00,$FB,$F8,$F5,$F4,$F5,$F8,$FB
        fcb     $00,$06,$0A,$0D,$0E,$0D,$0A,$06,$00,$FA,$F6,$F3,$F2,$F3,$F6,$FA
        fcb     $00,$07,$0D,$11,$12,$11,$0D,$07,$00,$F9,$F3,$EF,$EE,$EF,$F3,$F9

; Sixteen compact Formula-style silhouettes. Rendering shifts each row into
; two bytes, so this one table serves every horizontal pixel phase.
CarSpriteMasks:
        fcb     $00,$24,$24,$7E,$7E,$24,$24,$00
        fcb     $00,$30,$36,$7A,$5E,$6E,$0C,$00
        fcb     $00,$18,$38,$7E,$7E,$1C,$1A,$00
        fcb     $00,$1C,$74,$78,$1E,$2E,$3C,$00
        fcb     $00,$18,$7E,$18,$18,$7E,$18,$00
        fcb     $00,$38,$2E,$1E,$78,$74,$3C,$00
        fcb     $00,$18,$1C,$7E,$7E,$38,$58,$00
        fcb     $00,$0C,$6C,$5E,$7A,$76,$30,$00
        fcb     $00,$24,$24,$7E,$7E,$24,$24,$00
        fcb     $00,$30,$76,$7A,$5E,$6C,$0C,$00
        fcb     $00,$58,$38,$7E,$7E,$1C,$18,$00
        fcb     $00,$3C,$74,$78,$1E,$2E,$38,$00
        fcb     $00,$18,$7E,$18,$18,$7E,$18,$00
        fcb     $00,$3C,$2E,$1E,$78,$74,$1C,$00
        fcb     $00,$1A,$1C,$7E,$7E,$38,$18,$00
        fcb     $00,$0C,$6E,$5E,$7A,$36,$30,$00

; Two flame frames flicker before a separate helicopter moving object enters,
; carries the disabled car to safety, and leaves the playfield.
FlameSpriteMasks:
        fcb     $10,$38,$18,$7C,$3E,$7E,$3C,$18
        fcb     $08,$1C,$38,$7E,$7C,$3E,$7E,$3C
HelicopterSpriteMasks:
        fcb     $18,$FF,$3C,$18,$7E,$DB,$18,$18
        fcb     $81,$7E,$3C,$18,$7E,$DB,$18,$18
