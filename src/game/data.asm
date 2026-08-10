;==============================================================================
; Presentation, authored track, car art, and movement tables
;==============================================================================

TitleText:
        fcc     "SUPER SPRINT"
        fcb     0
SubtitleText:
        fcc     "THOMSON MO5 GRAND PRIX"
        fcb     0
TitleFeatureText:
        fcc     "8 TRACKS - FOUR CARS - FOUR LAPS"
        fcb     0
TitleControlText:
        fcc     "Q/D OR CURSORS STEER - T QUITS"
        fcb     0
TitleThrottleText:
        fcc     "SPACE GAS   DOWN BRAKE"
        fcb     0
TitleTrackText:
        fcc     "EIGHT CIRCUITS - PICK YOUR ROUTE"
        fcb     0
StartText:
        fcc     "PRESS SPACE TO CHOOSE"
        fcb     0
TrackSelectTitleText:
        fcc     "CHOOSE GRAND PRIX"
        fcb     0
TrackSelectCurrentBlankText:
        fcc     "          "
        fcb     0
TrackSelectHelpText:
        fcc     "LEFT RIGHT ROTATE"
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
RaceHudText:
        fcc     "             POS 1-SPEED 0      TIME 90 "
        fcb     0
RaceFieldText:
        fcc     "               1  1  1  1               "
        fcb     0

StatusReadyText:
        fcc     "GET READY - FOUR LAPS - BEAT THE DRONES "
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
StatusAttractText:
        fcc     "    DEMO MODE - ALL CARS AUTO DRIVE     "
        fcb     0
StatusResultsText:
        fcc     "RACE OVER  POSITION 1  FIRE NEXT TRACK  "
        fcb     0

; Cell graphics. A zero bitmap selects the background nibble of the attribute.
CellBlank:
        fcb     $00,$00,$00,$00,$00,$00,$00,$00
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
Circuit1TrackAscii:
        fcc     "........................................"
        fcc     "..............############.............."
        fcc     "..........####################.........."
        fcc     "........########################........"
        fcc     "......############################......"
        fcc     ".....##############################....."
        fcc     "...############..........############..."
        fcc     "...########..................########..."
        fcc     "..#######......................#######.."
        fcc     "..######........................######.."
        fcc     "..######........................######.."
        fcc     "..######........................######.."
        fcc     "..######........................######.."
        fcc     "..#######......................#######.."
        fcc     "...########..................########..."
        fcc     "...############..........############..."
        fcc     ".....##############################....."
        fcc     "......############################......"
        fcc     "........########################........"
        fcc     "..........####################.........."
        fcc     "..............############.............."
        fcc     "........................................"

; Circuits two through six are 40x22 road ribbons derived from the supplied
; silhouettes. Grass islands and intrusions enforce each route while the first
; six circuits share the MO5 bottom starting grid. Monaco's compact upper-right
; island separates the outward and return lanes around that otherwise broad
; loop.
Circuit2TrackAscii:
        fcc     ".........................############..."
        fcc     "..................####################.."
        fcc     ".............#########################.."
        fcc     "...........##################....#####.."
        fcc     ".........####################....#####.."
        fcc     "........##############################.."
        fcc     ".......#######....###################..."
        fcc     "......######.....#######......######...."
        fcc     "......#####.....######.######...###....."
        fcc     ".....#####......#################......."
        fcc     ".....####........##################....."
        fcc     ".....####.........##################...."
        fcc     ".....####...........####.....########..."
        fcc     ".....####.......................#####..."
        fcc     ".....#####......................#####..."
        fcc     "......#####...................######...."
        fcc     "......###########.......############...."
        fcc     ".......############################....."
        fcc     "........#########################......."
        fcc     "..........#####################........."
        fcc     "................##########.............."
        fcc     "........................................"

Circuit3TrackAscii:
        fcc     "........##.................#####........"
        fcc     ".......####.............###########....."
        fcc     "......######...........#############...."
        fcc     "......######...........##############..."
        fcc     ".....#########........#####....######..."
        fcc     ".....###########......####.......#####.."
        fcc     ".....####.########....####.......#####.."
        fcc     ".....####..########...####........####.."
        fcc     "....#####....#######..####........####.."
        fcc     "....####......#######.####........####.."
        fcc     "....####........##########........####.."
        fcc     "....####..........########........####.."
        fcc     "....####...........#######.......#####.."
        fcc     ".....####...........#######......#####.."
        fcc     ".....####............######.....#####..."
        fcc     ".....#####............#####...#######..."
        fcc     "......##############################...."
        fcc     "......#############################....."
        fcc     ".......###########################......"
        fcc     "........########################........"
        fcc     "........................................"
        fcc     "........................................"

Circuit4TrackAscii:
        fcc     "..........#########################....."
        fcc     ".......#############################...."
        fcc     "......###############################..."
        fcc     ".....################################..."
        fcc     ".....#####.....######............#####.."
        fcc     "....#####.....#########...........####.."
        fcc     "....#####.....###########.........####.."
        fcc     "....####.....#############........####.."
        fcc     "....####.....####...#######.......####.."
        fcc     "....####.....####.....######......####.."
        fcc     "....####.....####......#######....####.."
        fcc     "....####.....####.......########..####.."
        fcc     "....####.....####.........############.."
        fcc     "....####.....####..........##########..."
        fcc     "....#####....####............########..."
        fcc     ".....####....####..............#####...."
        fcc     ".....############...............####...."
        fcc     "......###########................##....."
        fcc     "......###########......................."
        fcc     ".......#########........................"
        fcc     "........................................"
        fcc     "........................................"

Circuit5TrackAscii:
        fcc     ".........######################........."
        fcc     "......#############################....."
        fcc     ".....###############################...."
        fcc     ".....################################..."
        fcc     "....######.....................######..."
        fcc     "....####.........................#####.."
        fcc     "....######.....##########........#####.."
        fcc     "....#######################.......####.."
        fcc     ".....#######################......####.."
        fcc     "......#######################.....####.."
        fcc     ".........######......########.....####.."
        fcc     ".............###############......####.."
        fcc     "............###############......#####.."
        fcc     "...........##############........#####.."
        fcc     "..........############..........#####..."
        fcc     "..........####................#######..."
        fcc     "..........##########################...."
        fcc     "..........#########################....."
        fcc     "..........#######################......."
        fcc     "...........####################........."
        fcc     "........................................"
        fcc     "........................................"

Circuit6TrackAscii:
        fcc     "........##................###..........."
        fcc     ".......######............########......."
        fcc     ".......#########.........#########......"
        fcc     "......###########.......############...."
        fcc     ".....####..######......####...#######..."
        fcc     ".....####.....###......####......####..."
        fcc     ".....####.....####....####.......####..."
        fcc     ".....###......###########.........###..."
        fcc     "....####.......##########.........####.."
        fcc     "....####........########..........####.."
        fcc     "....####.........#####............####.."
        fcc     "....####..........................####.."
        fcc     ".....###...........#####..........###..."
        fcc     ".....####.........########.......####..."
        fcc     ".....####.......############.....####..."
        fcc     ".....####......##############....####..."
        fcc     "......#############.....############...."
        fcc     ".......###########........#########....."
        fcc     ".......#########............#######....."
        fcc     "........#######..............#####......"
        fcc     "........................................"
        fcc     "........................................"

; Circuit seven uses a vertical ramp jump across its horizontal road. Both
; routes remain visible in the common map; feature collision requires the
; north/south route to be airborne through the crossing.
Circuit7TrackAscii:
        fcc     ".........................########......."
        fcc     ".....................################..."
        fcc     "....................#################..."
        fcc     "...................###################.."
        fcc     "..................##########....#######."
        fcc     "..................######..........#####."
        fcc     "..................#####............####."
        fcc     "..................####...........######."
        fcc     "......################################.."
        fcc     "....##################################.."
        fcc     "..####################################.."
        fcc     "..#################################....."
        fcc     "..######..........####.................."
        fcc     ".#####...........#####.................."
        fcc     ".#####...........#####.................."
        fcc     ".#####..........#####..................."
        fcc     ".######......########..................."
        fcc     ".###################...................."
        fcc     "..##################...................."
        fcc     "...##############......................."
        fcc     "....##########.........................."
        fcc     "........................................"

; Circuit eight follows the supplied ramp reference. The two-cell break in the
; upper connector is deliberately blocked and must be cleared in the air.
Circuit8TrackAscii:
        fcc     ".......########........................."
        fcc     "...################....................."
        fcc     "...################....................."
        fcc     "..#################....................."
        fcc     "..######....#######....................."
        fcc     ".#####.........#####...................."
        fcc     ".#####.........######..##########......."
        fcc     ".####..........######..############....."
        fcc     ".####...........#####..##############..."
        fcc     ".####............####..##############..."
        fcc     ".####..........................######..."
        fcc     ".####............................#####.."
        fcc     ".####.............................####.."
        fcc     ".####............................#####.."
        fcc     ".#####...........................#####.."
        fcc     ".######.........................#####..."
        fcc     "..###############............########..."
        fcc     "...#################################...."
        fcc     "....################################...."
        fcc     "....#############################......."
        fcc     "........######################.........."
        fcc     "........................................"

CircuitTrackPointers:
        fdb     Circuit1TrackAscii,Circuit2TrackAscii,Circuit3TrackAscii,Circuit4TrackAscii
        fdb     Circuit5TrackAscii,Circuit6TrackAscii,Circuit7TrackAscii,Circuit8TrackAscii

; A set collision bit is drivable.
TrackCollisionTiles:
        fcb     $00,$00,$00,$00,$00,$00,$00,$00
        fcb     $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
        fcb     $03,$07,$0F,$1F,$3F,$7F,$FF,$FF
        fcb     $C0,$E0,$F0,$F8,$FC,$FE,$FF,$FF
PixelBitMasks:
        fcb     $80,$40,$20,$10,$08,$04,$02,$01

; Four title racers occupy the first two rows. Their disjoint speed bands keep
; every color moving at a visibly different pace even as targets vary.
TitleCarStartX:
        fdb     312*8,232*8,152*8,72*8
TitleCarRows:
        fcb     0,1,0,1
TitleCarInitialSpeeds:
        fcb     8,12,16,20

; Starting grids, in 1/8-pixel fixed point. Every circuit keeps the same
; stagger and line clearance as Monza, while its X positions follow the clear
; cross-section selected on that circuit's lower straight.
Circuit1CarStartX:
        fdb     124*8,144*8,144*8,124*8
Circuit2CarStartX:
        fdb     124*8,144*8,144*8,124*8
Circuit3CarStartX:
        fdb     180*8,200*8,200*8,180*8
Circuit4CarStartX:
        fdb     60*8,80*8,80*8,60*8
Circuit5CarStartX:
        fdb     172*8,192*8,192*8,172*8
Circuit6CarStartX:
        fdb     68*8,88*8,88*8,68*8
Circuit7CarStartX:
        fdb     76*8,96*8,96*8,76*8
Circuit8CarStartX:
        fdb     124*8,144*8,144*8,124*8
CircuitCarStartXPointers:
        fdb     Circuit1CarStartX,Circuit2CarStartX,Circuit3CarStartX,Circuit4CarStartX
        fdb     Circuit5CarStartX,Circuit6CarStartX,Circuit7CarStartX,Circuit8CarStartX
CarStartY:
        fdb     148*8,138*8,148*8,138*8
CarStartHeading:
        fcb     0,0,0,0
CarColors:
        fcb     COLOR_PLAYER_ONE,COLOR_PLAYER_TWO
        fcb     COLOR_PLAYER_THREE,COLOR_DRONE
CarCruiseSpeed:
        fcb     0,48,44,52

; Eight broad-road candidates per circuit. A randomized odd stride selects
; two distinct cells for persistent oil spills each heat.
Circuit1ObstacleCandidateX:
        fcb     33,28,23,18,13,6,4,34
Circuit1ObstacleCandidateY:
        fcb     11,5,4,4,5,9,11,9
Circuit2ObstacleCandidateX:
        fcb     30,25,34,25,20,16,8,16
Circuit2ObstacleCandidateY:
        fcb     11,10,3,5,7,4,8,18
Circuit3ObstacleCandidateX:
        fcb     34,35,34,24,24,17,12,7
Circuit3ObstacleCandidateY:
        fcb     14,8,3,3,8,8,6,14
Circuit4ObstacleCandidateX:
        fcb     14,15,16,21,26,35,35,31
Circuit4ObstacleCandidateY:
        fcb     14,7,1,6,10,13,8,2
Circuit5ObstacleCandidateX:
        fcb     34,35,34,23,23,11,10,19
Circuit5ObstacleCandidateY:
        fcb     14,8,3,2,7,1,8,12
Circuit6ObstacleCandidateX:
        fcb     7,18,15,25,34,31,35,11
Circuit6ObstacleCandidateY:
        fcb     14,9,5,4,14,3,6,2
Circuit7ObstacleCandidateX:
        fcb     14,24,20,25,33,37,34,9
Circuit7ObstacleCandidateY:
        fcb     10,10,4,3,2,5,9,9
Circuit8ObstacleCandidateX:
        fcb     27,33,13,8,4,3,30,4
Circuit8ObstacleCandidateY:
        fcb     8,9,3,2,5,10,8,2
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

; Ordered targets trace a safe racing line for each circuit. The last target
; sits on or immediately beyond the finish line so wrapping to target zero is
; also the completed-lap event. The twin-lobes circuit uses 32 points to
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
        fdb     228,268,276,204,164,140,196,268
        fdb     284,228,116,76,52,52,92,164
Circuit2AiWaypointY:
        fcb     140,124,100,76,84,68,36,52
        fcb     12,12,28,44,76,108,140,148
Circuit2AiWaypointSpeed:
        fcb     46,34,30,38,34,30,34,30
        fcb     30,46,46,38,38,34,38,46

Circuit3AiWaypointX:
        fdb     268,284,284,268,228,196,188,196
        fdb     140,84,68,52,44,68,92,236
Circuit3AiWaypointY:
        fcb     124,92,52,20,12,20,84,116
        fcb     68,36,12,44,84,140,140,140
Circuit3AiWaypointSpeed:
        fcb     38,38,38,34,38,30,38,30
        fcb     46,38,30,46,38,30,46,38

Circuit4AiWaypointX:
        fdb     116,116,132,172,212,252,268,284
        fdb     284,268,92,60,44,44,60,92
Circuit4AiWaypointY:
        fcb     140,60,36,52,84,108,124,84
        fcb     36,12,12,20,52,100,140,140
Circuit4AiWaypointSpeed:
        fcb     30,38,30,46,46,46,30,38
        fcb     38,34,46,34,38,38,30,46

Circuit5AiWaypointX:
        fdb     268,284,284,268,220,92,52,52
        fdb     92,188,212,188,108,92,92,228
Circuit5AiWaypointY:
        fcb     124,92,52,20,12,12,20,60
        fcb     68,60,76,92,100,116,140,140
Circuit5AiWaypointSpeed:
        fcb     34,38,38,34,46,46,30,30
        fcb     46,38,30,38,38,34,30,38

Circuit6AiWaypointX:
        fdb     116,124,132,148,172,188,200,216
        fdb     220,268,272,284,280,272,252,220
        fdb     196,184,164,140,124,116,100,76
        fdb     56,44,44,44,52,61,60,108
Circuit6AiWaypointY:
        fcb     136,128,120,112,108,112,124,128
        fcb     136,140,124,100,44,24,24,12
        fcb     28,52,64,68,56,32,16,12
        fcb     24,48,76,108,128,128,140,140
Circuit6AiWaypointSpeed:
        fcb     30,30,34,38,30,30,34,38
        fcb     38,34,38,38,34,30,34,38
        fcb     30,34,34,30,30,30,34,38
        fcb     34,38,38,38,34,38,38,34

Circuit7AiWaypointX:
        fdb     120,152,160,160,208,272,296,280
        fdb     160,112,56,32,32,48,96,120
Circuit7AiWaypointY:
        fcb     136,120,56,32,16,16,48,80
        fcb     80,80,88,88,120,152,152,136
Circuit7AiWaypointSpeed:
        fcb     46,38,38,36,42,46,34,34
        fcb     44,38,40,34,34,40,46,46

Circuit8AiWaypointX:
        fdb     224,272,288,280,248,216,152,136
        fdb     112,32,24,24,40,80,120,160
Circuit8AiWaypointY:
        fcb     152,136,104,80,64,64,64,40
        fcb     16,16,56,112,144,152,152,152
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

; Eight ordered gates follow each circuit's enforced ribbon, ending at finish.
; The denser sequence puts a missed-checkpoint sentinel shortly after every
; ambiguous merge instead of deferring the warning to the end of a long leg.
Circuit1PlayerGateX:
        fdb     220,270,260,160,80,26,34,160
Circuit1PlayerGateY:
        fcb     140,100,52,24,34,70,116,140
Circuit2PlayerGateX:
        fdb     268,204,140,183,268,116,52,164
Circuit2PlayerGateY:
        fcb     124,76,76,36,12,28,108,148
Circuit3PlayerGateX:
        fdb     284,268,196,164,108,52,68,236
Circuit3PlayerGateY:
        fcb     92,20,20,92,52,44,140,140
Circuit4PlayerGateX:
        fdb     116,140,228,284,268,60,44,92
Circuit4PlayerGateY:
        fcb     84,44,92,84,12,20,100,140
Circuit5PlayerGateX:
        fdb     284,268,92,52,192,140,92,224
Circuit5PlayerGateY:
        fcb     92,20,12,60,92,100,112,140
Circuit6PlayerGateX:
        fdb     164,216,284,220,140,76,44,108
Circuit6PlayerGateY:
        fcb     108,128,100,12,68,12,108,140
Circuit7PlayerGateX:
        fdb     160,160,272,280,112,32,48,128
Circuit7PlayerGateY:
        fcb     112,32,16,80,80,88,152,152
Circuit8PlayerGateX:
        fdb     272,280,216,136,32,24,80,176
Circuit8PlayerGateY:
        fcb     136,80,64,40,16,112,152,152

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
        fdb     268,204,140,183,268,116,52,164
Circuit2PlayerRecoveryY:
        fcb     124,76,76,36,12,28,108,148
Circuit3PlayerRecoveryX:
        fdb     284,268,196,164,108,52,68,236
Circuit3PlayerRecoveryY:
        fcb     92,20,20,92,52,44,140,140
Circuit4PlayerRecoveryX:
        fdb     116,140,228,284,268,60,44,92
Circuit4PlayerRecoveryY:
        fcb     84,44,92,84,12,20,100,140
Circuit5PlayerRecoveryX:
        fdb     284,268,92,52,192,140,92,224
Circuit5PlayerRecoveryY:
        fcb     92,20,12,60,92,100,112,140
Circuit6PlayerRecoveryX:
        fdb     164,216,284,220,140,76,44,108
Circuit6PlayerRecoveryY:
        fcb     108,128,100,12,68,12,108,140
Circuit7PlayerRecoveryX:
        fdb     160,160,272,280,112,32,48,128
Circuit7PlayerRecoveryY:
        fcb     112,32,16,80,80,88,152,152
Circuit8PlayerRecoveryX:
        fdb     272,280,216,136,32,24,80,176
Circuit8PlayerRecoveryY:
        fcb     136,80,64,40,16,112,152,152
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
        fcb     20,20,27,12,26,13,14,20
CircuitFinishTopRow:
        fcb     16,17,16,16,16,16,16,17
; Exclusive lower bounds extend every stripe through the last road cell so the
; checker pattern meets both curbs of the selected lower straight.
CircuitFinishBottomRow:
        fcb     21,21,20,20,20,20,20,21
CircuitArrow1Column:
        fcb     27,24,24,10,24,12,28,22
CircuitArrow1Row:
        fcb     16,18,18,18,18,18,10,18
CircuitArrow1Direction:
        fcb     TRACK_ARROW_RIGHT,TRACK_ARROW_RIGHT,TRACK_ARROW_RIGHT
        fcb     TRACK_ARROW_RIGHT,TRACK_ARROW_RIGHT,TRACK_ARROW_RIGHT
        fcb     TRACK_ARROW_LEFT,TRACK_ARROW_RIGHT
CircuitArrow2Column:
        fcb     12,20,28,20,20,29,10,28
CircuitArrow2Row:
        fcb     2,2,2,2,2,2,10,8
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
