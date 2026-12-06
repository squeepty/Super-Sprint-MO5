;==============================================================================
; Super Sprint MO5
; Shared hardware and game constants
;==============================================================================

PROGRAM_ORIGIN          equ     $4000
STACK_TOP               equ     $9FFF
STACK_GUARD             equ     $9800

; MO5 video and hardware I/O.
VIDEO_BITMAP_BASE       equ     $0000
VIDEO_COLOR_BASE        equ     VIDEO_BITMAP_BASE
VIDEO_BANK_SELECT       equ     $A7C0
KEYBOARD_PORT           equ     $A7C1
SYSTEM_PIA_CRB          equ     $A7C3
SOUND_BUZZER_PORT       equ     KEYBOARD_PORT
SOUND_BUZZER_BIT        equ     $01
SOUND_TYPE_NONE         equ     0
SOUND_TYPE_ENGINE       equ     1
SOUND_TYPE_SKID         equ     2
SOUND_TYPE_COUNTDOWN    equ     3
SOUND_TYPE_START        equ     4
SOUND_TYPE_CRASH        equ     5
SOUND_TYPE_FINISH       equ     6
SOUND_AMBIENT_CYCLES    equ     4
SOUND_EVENT_CYCLES      equ     6
SOUND_MAX_DELAY         equ     24
JOYPAD_DPAD_PORT        equ     $A7CC
JOYPAD_FIRE_PORT        equ     $A7CD
JOYPAD_CRA              equ     $A7CE
JOYPAD_CRB              equ     $A7CF
GATE_ARRAY_FRAME_STATUS equ     $A7E7
GATE_ARRAY_ACTIVE_MASK  equ     $80

; Display geometry.
VIDEO_BYTES_PER_ROW     equ     40
VIDEO_ROWS              equ     200
VIDEO_BITMAP_BYTES      equ     8000
VIDEO_BITMAP_WORDS      equ     4000
VIDEO_COLOR_BYTES       equ     VIDEO_BITMAP_BYTES
TEXT_CELL_HEIGHT        equ     8
TEXT_COLUMNS            equ     40
TEXT_ROWS               equ     25

; MO5 attributes hold one foreground (high nibble) and one background (low
; nibble) for each horizontal byte.  The track uses background colour so the
; foreground remains available for curbs, markings, and moving cars.
COLOR_BACKGROUND        equ     $00
COLOR_TEXT              equ     $70
COLOR_TITLE             equ     $E0
COLOR_GRASS             equ     $0A
COLOR_GRASS_TEXTURE     equ     $8A
COLOR_ROAD              equ     $08
COLOR_CURB              equ     $E8
COLOR_LINE              equ     $78
COLOR_TEXT_GRASS        equ     $7A
COLOR_TITLE_GRASS       equ     $EA
COLOR_PLAYER_ONE        equ     $30
COLOR_PLAYER_TWO        equ     $90
COLOR_PLAYER_THREE      equ     $60
COLOR_TITLE_VERSION     equ     COLOR_PLAYER_TWO
COLOR_DRONE             equ     $20
COLOR_FLAME             equ     COLOR_PLAYER_TWO
COLOR_HELICOPTER        equ     $70
COLOR_WARNING           equ     $90
COLOR_WARNING_DIM       equ     $10
COLOR_MINI_TRACK        equ     $8A
COLOR_MINI_TRACK_SELECTED equ   $EA
COLOR_OIL               equ     COLOR_ROAD
COLOR_WATER             equ     $60
COLOR_SKID              equ     $00
COLOR_DUST              equ     $B0
COLOR_START_LIGHT_OFF   equ     $80
COLOR_START_RED         equ     COLOR_PLAYER_TWO
COLOR_START_YELLOW      equ     COLOR_PLAYER_ONE
COLOR_START_GREEN       equ     COLOR_DRONE

; Normalized input.
DPAD_UP_MASK            equ     %00000001
DPAD_DOWN_MASK          equ     %00000010
DPAD_LEFT_MASK          equ     %00000100
DPAD_RIGHT_MASK         equ     %00001000
JOYPAD_FIRE_MASK        equ     %01000000
ACTION_THROTTLE_MASK    equ     %00000001
ACTION_TRACK_SELECT_MASK equ    %00000010

KEY_CURSOR_RIGHT_SELECTOR equ   $32
KEY_CURSOR_DOWN_SELECTOR equ    $42
KEY_CURSOR_LEFT_SELECTOR equ    $52
KEY_CURSOR_UP_SELECTOR   equ     $62
KEY_UP_SELECTOR         equ     $4A
KEY_DOWN_SELECTOR       equ     $46
KEY_LEFT_SELECTOR       equ     $56
KEY_RIGHT_SELECTOR      equ     $36
KEY_TRACK_SELECT_SELECTOR equ   $1A
KEY_THROTTLE_SELECTOR   equ     $40

MODE_SOLO               equ     0
MODE_JOYSTICKS          equ     1
MODE_MIXED              equ     2
MODE_KEYBOARD           equ     3

; Presentation.
GAME_STATE_TITLE        equ     0
GAME_STATE_RACE         equ     1
GAME_STATE_RESULTS      equ     2
GAME_STATE_TRACK_SELECT equ     3

RACE_PHASE_COUNTDOWN    equ     0
RACE_PHASE_ACTIVE       equ     1
RACE_PHASE_FINISHED     equ     2
RACE_LAPS               equ     3
RACE_FINISHERS_TO_END   equ     3
CIRCUIT_COUNT           equ     8
VIDEO_FRAMES_PER_SECOND equ     50
RACE_UPDATES_PER_SECOND equ     25
RACE_COUNTDOWN_FRAMES   equ     VIDEO_FRAMES_PER_SECOND*3
RACE_TIME_SECONDS       equ     90
ATTRACT_IDLE_FRAMES     equ     VIDEO_FRAMES_PER_SECOND*20
ATTRACT_PLAY_FRAMES     equ     RACE_UPDATES_PER_SECOND*20
WRONG_DIRECTION_FRAMES  equ     RACE_UPDATES_PER_SECOND*2
WRONG_DIRECTION_CHECKPOINTS equ  2

; The race-start gantry is a 10x4-cell overlay centred over the playfield.
START_SIGNAL_LEFT_COLUMN equ    15
START_SIGNAL_TOP_ROW    equ     10
START_SIGNAL_WIDTH      equ     10
START_SIGNAL_HEIGHT     equ     4
START_SIGNAL_TRACK_TOP  equ     START_SIGNAL_TOP_ROW-TRACK_SCREEN_ROW
START_SIGNAL_RED_COLUMN equ     START_SIGNAL_LEFT_COLUMN+1
START_SIGNAL_YELLOW_COLUMN equ  START_SIGNAL_LEFT_COLUMN+4
START_SIGNAL_GREEN_COLUMN equ   START_SIGNAL_LEFT_COLUMN+7
START_SIGNAL_RED_MASK   equ     %00000001
START_SIGNAL_YELLOW_MASK equ    %00000010
START_SIGNAL_GREEN_MASK equ     %00000100

; The top two text rows are HUD; the bottom row is status.
TRACK_SCREEN_ROW        equ     2
TRACK_WIDTH_CELLS       equ     40
TRACK_HEIGHT_CELLS      equ     22
TRACK_CELL_COUNT        equ     TRACK_WIDTH_CELLS*TRACK_HEIGHT_CELLS
TRACK_PIXEL_WIDTH       equ     TRACK_WIDTH_CELLS*8
TRACK_PIXEL_HEIGHT      equ     TRACK_HEIGHT_CELLS*8

; Track tile identifiers reserved by the renderer/collision contract.
TRACK_TILE_BLOCKED      equ     0
TRACK_TILE_DRIVABLE     equ     1
TRACK_TILE_CURVE_LEFT   equ     2
TRACK_TILE_CURVE_RIGHT  equ     3
TRACK_ARROW_RIGHT       equ     0
TRACK_ARROW_LEFT        equ     1

; Fixed car pool. Positions use 13-bit unsigned 1/8-pixel fixed point, enough
; for all 320 horizontal pixels without a multiply in the movement hot path.
CAR_COUNT               equ     4
CAR_HEADING_COUNT       equ     16
CAR_SUBPIXEL_BITS       equ     3
CAR_SPRITE_WIDTH        equ     8
CAR_SPRITE_HEIGHT       equ     8
CAR_MAX_SPEED           equ     63
CAR_CRASH_SPEED         equ     61
TITLE_CAR_SPEED_PERIOD  equ     24
TITLE_CAR_SPEED_VARIATION equ   3
TRACK_IMPACT_TURN       equ     2
CAR_HIT_GRACE_FRAMES    equ     20
CAR_RECOVERY_GRACE_FRAMES equ  10
CAR_FINISH_COAST_FRAMES equ     12
PLAYER_TRACK_ESCAPE_FRAMES equ  16
OBSTACLE_COUNT          equ     2
OBSTACLE_CANDIDATE_COUNT equ    8
OBSTACLE_CANDIDATE_MASK equ     OBSTACLE_CANDIDATE_COUNT-1
OBSTACLE_MIN_MANHATTAN_DISTANCE equ 15
OBSTACLE_TYPE_OIL       equ     0
OBSTACLE_TYPE_WATER     equ     1
OIL_HEADING_CHANGE      equ     1
OBSTACLE_COOLDOWN_FRAMES equ    16
SURFACE_FEEDBACK_COUNT  equ     3
SURFACE_FEEDBACK_NONE   equ     0
SURFACE_FEEDBACK_SKID   equ     1
SURFACE_FEEDBACK_DUST   equ     2
SURFACE_FEEDBACK_FRAMES equ     6
SKID_MIN_SPEED          equ     32
PLAYER_CRASH_NONE       equ     0
PLAYER_CRASH_FLAME      equ     1
PLAYER_CRASH_HELICOPTER_ENTER equ 2
PLAYER_CRASH_HELICOPTER_CARRY equ 3
PLAYER_CRASH_HELICOPTER_EXIT equ 4
PLAYER_CRASH_FLAME_FRAMES equ  18
PLAYER_HELICOPTER_ENTER_FRAMES equ 96
PLAYER_HELICOPTER_CARRY_FRAMES equ 96
PLAYER_HELICOPTER_EXIT_FRAMES equ 96
PLAYER_HELICOPTER_STEP  equ     40
PLAYER_HELICOPTER_CARRY_OFFSET equ 32
PLAYER_MAX_X_FIXED      equ     (TRACK_PIXEL_WIDTH-CAR_SPRITE_WIDTH)*8+7
PLAYER_MAX_Y_FIXED      equ     (TRACK_PIXEL_HEIGHT-CAR_SPRITE_HEIGHT)*8+7
PLAYER_HELICOPTER_CENTER_X equ  PLAYER_MAX_X_FIXED/2
AI_WAYPOINT_COUNT       equ     16
AI_DENSE_WAYPOINT_COUNT equ     32
AI_WAYPOINT_RADIUS      equ     6
AI_ONE_SPEED_SCALE_256  equ     230
AI_PEAK_WAYPOINT_SPEED  equ     50
AI_ONE_PEAK_SPEED_BONUS equ     4
AI_TWO_PEAK_SPEED_BONUS equ     8
AI_FAST_WAYPOINT_MIN_SPEED equ  46
AI_DENSE_FAST_WAYPOINT_MIN_SPEED equ 38
AI_FAST_SECTION_SPEED_BONUS equ 8
PLAYER_GATE_COUNT       equ     8
PLAYER_GATE_RADIUS_X    equ     24
PLAYER_GATE_RADIUS_Y    equ     20
; The final gate becomes active when the 8-pixel car first overlaps the
; rendered finish stripe, rather than anywhere in a normal broad checkpoint.
PLAYER_FINISH_GATE_RADIUS_X equ  8
PLAYER_GATE_NO_ZONE     equ     $FF

; Circuit-specific elevation mechanics. Airborne cars ignore traffic and the
; crossed route until their fixed timer expires on the landing side.
CIRCUIT_VERTICAL_RAMP_INDEX equ  6
CIRCUIT_RAMP_INDEX      equ     7
CIRCUIT_TWIN_LOBES_INDEX equ    5
CAR_LAYER_GROUND        equ     0
RAMP_AIR_FRAMES         equ     27
RAMP_LAUNCH_SPEED       equ     48
RAMP_TRIGGER_Y_MIN      equ     64
RAMP_TRIGGER_Y_MAX      equ     87
RAMP_WEST_TRIGGER_X_MIN equ     192
RAMP_WEST_TRIGGER_X_MAX equ     215
RAMP_EAST_TRIGGER_X_MIN equ     152
RAMP_EAST_TRIGGER_X_MAX equ     175
RAMP_GAP_X_MIN          equ     176
RAMP_GAP_X_MAX          equ     191
RAMP_GAP_Y_MIN          equ     56
RAMP_GAP_Y_MAX          equ     95
VERTICAL_RAMP_X_MIN     equ     144
VERTICAL_RAMP_X_MAX     equ     168
VERTICAL_RAMP_NORTH_TRIGGER_Y_MIN equ 56
VERTICAL_RAMP_NORTH_TRIGGER_Y_MAX equ 79
VERTICAL_RAMP_SOUTH_TRIGGER_Y_MIN equ 96
VERTICAL_RAMP_SOUTH_TRIGGER_Y_MAX equ 119
VERTICAL_RAMP_GAP_X_MIN equ     144
VERTICAL_RAMP_GAP_X_MAX equ     175
VERTICAL_RAMP_GAP_Y_MIN equ     80
VERTICAL_RAMP_GAP_Y_MAX equ     95
