;==============================================================================
; Writable race state
;==============================================================================

ControlMode:
        fcb     MODE_SOLO
HumanCount:
        fcb     1
GameState:
        fcb     GAME_STATE_TITLE
FrameCounter:
        fcb     0
RacePhase:
        fcb     RACE_PHASE_COUNTDOWN
RaceCountdown:
        fcb     0
RaceTimeSeconds:
        fcb     RACE_TIME_SECONDS
RaceTimeFrames:
        fcb     RACE_UPDATES_PER_SECOND
RaceStatusTimer:
        fcb     0
PlayerWarningTimer:
        fcb     0,0
WarningDrivers:
        fcb     0
RaceStartSignalState:
        fcb     0
RaceStartSignalVisible:
        fcb     0
RacePosition:
        fcb     1,0
RaceFinishCount:
        fcb     0
PlayerLapTime:
        fdb     0,0
RaceBestLapTime:
        fdb     0,0
; Best human lap in 25 Hz ticks for each circuit. Zero means no record yet;
; these survive new heats and circuit changes until the program is reloaded.
CircuitLapRecords:
        rmb     CIRCUIT_COUNT*2
CurrentCar:
        fcb     0
CarsDrawn:
        fcb     0
TrackIndex:
        fcb     0
AttractMode:
        fcb     0
AttractRandom:
        fcb     $A5
TitleIdleFrames:
        fdb     0
TitleCarX:
        rmb     CAR_COUNT*2
TitleCarDrawX:
        rmb     CAR_COUNT*2
TitleCarSpeed:
        rmb     CAR_COUNT
TitleCarTargetSpeed:
        rmb     CAR_COUNT
TitleCarSpeedTimer:
        rmb     CAR_COUNT
TitleCarVisible:
        rmb     CAR_COUNT
AttractPlayFrames:
        fdb     0
MiniTrackIndex:
        fcb     0
MiniTrackColor:
        fcb     COLOR_MINI_TRACK
MiniTrackBits:
        fcb     0
MiniTrackRows:
        fcb     0
MiniTrackGroups:
        fcb     0
MiniTrackDestination:
        fdb     0
TrackDataOffset:
        fcb     0
SelectedTrackPointer:
        fdb     0
; Active circuit palette: textured grass, road, curb, and marking attributes.
; Keeping these contiguous lets LoadSelectedTrack copy two words from the
; interleaved palette table.
SelectedGrassColor:
        fcb     COLOR_GRASS_TEXTURE
SelectedRoadColor:
        fcb     COLOR_ROAD
SelectedCurbColor:
        fcb     COLOR_CURB
SelectedLineColor:
        fcb     COLOR_LINE
SelectedAiWaypointXPointer:
        fdb     0
SelectedAiWaypointYPointer:
        fdb     0
SelectedAiWaypointSpeedPointer:
        fdb     0
        ifdef   CLASSIC_TRACKS
SelectedPlayerGateXPointer:
        fdb     0
SelectedPlayerGateYPointer:
        fdb     0
        else
SelectedPlayerGateBoundsPointer:
        fdb     0
        endc
SelectedPlayerRecoveryXPointer:
        fdb     0
SelectedPlayerRecoveryYPointer:
        fdb     0
SelectedPlayerGateHeadingPointer:
        fdb     0
PlayerGateIndex:
        fcb     0,0
PlayerGateZone:
        fcb     PLAYER_GATE_COUNT-1,0
PlayerGateProbe:
        fcb     0
PlayerWrongDirectionCount:
        fcb     0,0
PlayerWrongDirectionGate:
        fcb     PLAYER_GATE_NO_ZONE,0

; Four cars in structure-of-arrays form. X/Y are unsigned 1/8-pixel fixed
; point words. The logical coordinate is the sprite's top-left track pixel.
CarXFixed:
        rmb     CAR_COUNT*2
CarYFixed:
        rmb     CAR_COUNT*2
CarSpeed:
        rmb     CAR_COUNT
CarHeading:
        rmb     CAR_COUNT
CarLap:
        rmb     CAR_COUNT
CarCheckpoint:
        rmb     CAR_COUNT
CarWaypoint:
        rmb     CAR_COUNT
CarFinished:
        rmb     CAR_COUNT
CarLayer:
        rmb     CAR_COUNT
CarAirTimer:
        rmb     CAR_COUNT
; A final-lap crossing is recorded immediately for race order, then coasts
; straight for a few frames before CarFinished is latched and speed is cleared.
CarFinishTimer:
        rmb     CAR_COUNT
CarObstacleCooldown:
        rmb     CAR_COUNT

; Three short-lived road overlays form a sparse skid trail or a curb-impact
; dust puff. They are redrawn behind cars and restore their static cells when
; their timers expire.
SurfaceFeedbackX:
        rmb     SURFACE_FEEDBACK_COUNT*2
SurfaceFeedbackY:
        rmb     SURFACE_FEEDBACK_COUNT
SurfaceFeedbackTimer:
        rmb     SURFACE_FEEDBACK_COUNT
SurfaceFeedbackKind:
        rmb     SURFACE_FEEDBACK_COUNT
SurfaceFeedbackNext:
        fcb     0

; Each 8x8 car touches two video bytes on every scanline. Saved draw positions
; let the renderer restore the old static footprints immediately before the
; next sprite pass; matching erase/draw priority bounds each car's blank time.
CarRenderAddress:
        rmb     CAR_COUNT*2
CarDrawX:
        rmb     CAR_COUNT*2
CarDrawY:
        rmb     CAR_COUNT
CarDrawHeading:
        rmb     CAR_COUNT
CarBackBitmap:
        rmb     CAR_COUNT*16
CarBackColor:
        rmb     CAR_COUNT*16
; Helicopters are separate moving objects so a crashed car remains visible
; while the aircraft approaches, carries it, and departs.
HelicopterDrawn:
        rmb     CAR_COUNT
HelicopterDrawX:
        rmb     CAR_COUNT*2
HelicopterDrawY:
        rmb     CAR_COUNT

; Two separated persistent oil/water spills are selected from eight safe
; per-circuit candidates at the start of each heat.
ObstacleColumn:
        rmb     OBSTACLE_COUNT
ObstacleRow:
        rmb     OBSTACLE_COUNT
ObstacleType:
        rmb     OBSTACLE_COUNT
ObstacleCandidateXPointer:
        fdb     0
ObstacleCandidateYPointer:
        fdb     0
ObstacleBuildIndex:
        fcb     0
ObstacleCandidateIndex:
        fcb     0
ObstacleProbeColumn:
        fcb     0
ObstacleProbeRow:
        fcb     0
ObstacleProbeIndex:
        fcb     0

; One mutable active track map, expanded from the packed circuit definition.
ActiveTrackMap:
        rmb     TRACK_CELL_COUNT
TrackTileScratch:
        rmb     8

; Track collision query scratch.
ProbePixelX:
        fdb     0
ProbePixelY:
        fcb     0
ProbeMapOffset:
        fdb     0

; Physics and rules scratch.
OldCarX:
        fdb     0
OldCarY:
        fdb     0
; Every car owns a centreline recovery point and the same contact/crash state.
; The player aliases identify element zero for the checkpoint/lap code.
CarSafeXFixed:
PlayerSafeX:
        rmb     CAR_COUNT*2
CarSafeYFixed:
PlayerSafeY:
        rmb     CAR_COUNT*2
CarSafeHeading:
PlayerSafeHeading:
        rmb     CAR_COUNT
CarSafeLayer:
PlayerSafeLayer:
        rmb     CAR_COUNT
CarCollisionGrace:
PlayerCarCollisionGrace:
        rmb     CAR_COUNT
CarTrackEscape:
PlayerTrackEscape:
        rmb     CAR_COUNT
CarCrashState:
PlayerCrashState:
        rmb     CAR_COUNT
CarCrashTimer:
PlayerCrashTimer:
        rmb     CAR_COUNT
CarStuckTimer:
        rmb     CAR_COUNT
CarHelicopterXFixed:
        rmb     CAR_COUNT*2
CarHelicopterYFixed:
        rmb     CAR_COUNT*2
CarHelicopterExitXFixed:
        rmb     CAR_COUNT*2
PhysicsPixelX:
        fdb     0
PhysicsPixelY:
        fcb     0
PhysicsDelta:
        fcb     0
TrackFeatureBlocked:
        fcb     0
TrackBlockedCorners:
        fcb     0
TrackImpactHeading:
        fcb     $FF
DesiredHeading:
        fcb     0
AiDirectionX:
        fcb     0
AiDirectionY:
        fcb     0
AiAbsX:
        fcb     0
AiAbsY:
        fcb     0
        ifndef  CLASSIC_TRACKS
WideDronePaceTick:
        fcb     0
WideDroneSteerPhase:
        rmb     CAR_COUNT
        endc
CollisionOther:
        fcb     0
CollisionCurrentX:
        fdb     0
CollisionCurrentY:
        fdb     0

; Renderer scratch.
RenderColumn:
        fcb     0
RenderRow:
        fcb     0
RenderMapPointer:
        fdb     0
RenderSpritePointer:
        fdb     0
RenderAddress:
        fdb     0
RenderPhase:
        fcb     0
RenderColor:
        fcb     0
RenderRows:
        fcb     0
FootprintLeft:
        fcb     0
FootprintRight:
        fcb     0
FootprintTop:
        fcb     0
FootprintBottom:
        fcb     0
