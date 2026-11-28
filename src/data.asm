; =========================================================================
; data.asm - constants, shared data tables and runtime variables
; Included from main.asm. No code and no ORG in this file.
; =========================================================================
; TEAM OWNERSHIP (Project Guide): Shared constants/data supporting the assigned modules;
; Mahad - Module 3 (level map/tile data); other runtime data is shared by the engine modules.

MAP_COLS        equ 60
MAP_ROWS        equ 12
TILE_SIZE       equ 16
WORLD_W         equ MAP_COLS * TILE_SIZE      ; 960 pixels
MAX_CAMERA_X    equ WORLD_W - SCREEN_W        ; 640 pixels
MARIO_START_X   equ 32
MARIO_START_Y   equ 144

MAX_ENEMIES     equ 8
ENEMY_STRUCT_SZ equ 16

; -------------------------------------------------------------------------
; TILE ID CONSTANTS
; -------------------------------------------------------------------------
T_EMPTY         equ 0
T_GROUND_TOP    equ 1
T_GROUND_DEEP   equ 2
T_BRICK         equ 3
T_QBLOCK_COIN   equ 4
T_QBLOCK_MUSH   equ 5
T_USED          equ 6
T_PIPE_TL       equ 7
T_PIPE_TR       equ 8
T_PIPE_BL       equ 9
T_PIPE_BR       equ 10
T_STONE         equ 11
T_POLE_TOP      equ 12
T_POLE          equ 13
T_COIN          equ 14

; -------------------------------------------------------------------------
; ENEMY TYPES & STATES
; -------------------------------------------------------------------------
EN_NONE         equ 0
EN_GOOMBA       equ 1
EN_KOOPA        equ 2

ES_DEAD         equ 0
ES_WALK         equ 1
ES_FLAT         equ 2
ES_SHELL_IDLE   equ 3
ES_SHELL_MOVE   equ 4

; -------------------------------------------------------------------------
; 8.8 FIXED-POINT PHYSICS CONSTANTS (TUNED FOR 24 FPS)
; -------------------------------------------------------------------------
ACCEL_WALK      equ 0028h       ; 0.156 px/frame^2
ACCEL_RUN       equ 003Ch       ; 0.234 px/frame^2
ACCEL_AIR       equ 001Eh       ; 0.117 px/frame^2
FRICTION_GND    equ 0024h       ; 0.141 px/frame^2
SKID_DECEL      equ 0048h       ; 0.281 px/frame^2
DRAG_AIR        equ 0006h       ; 0.023 px/frame^2

MAX_VX_WALK     equ 01C0h       ; 1.75 px/frame
MAX_VX_RUN      equ 02C0h       ; 2.75 px/frame

JUMP_VEL_WALK   equ -0480h      ; -4.50 px/frame
JUMP_VEL_RUN    equ -04C0h      ; -4.75 px/frame
JUMP_CUTOFF     equ -0200h      ; -2.00 px/frame when Space is released
JUMP_HOLD_MAX   equ 10          ; frames of variable jump boost
GRAV_HOLD       equ 0024h       ; reduced gravity while holding jump
GRAV_NORMAL     equ 0054h       ; normal gravity
MAX_VY_FALL     equ 0580h       ; +5.50 px/frame terminal fall

GOOMBA_SPEED    equ 0080h       ; 0.50 px/frame
KOOPA_SPEED     equ 00A0h       ; 0.625 px/frame
SHELL_SPEED     equ 0300h       ; 3.00 px/frame
SHELL_KICK_GRACE equ 8         ; frames before a kicked shell can hit Mario

; -------------------------------------------------------------------------
; PALETTE SIZE
; -------------------------------------------------------------------------
PAL_TOTAL_COLORS equ 37

stomp_table         dw 100,200,400,500,800,1000,2000,4000,5000,8000

cloud_positions     dw 48,26,176,36,336,24,512,34,688,26,848,32
hill_positions      dw 16,224,480,736
bush_positions      dw 112,336,448,624,720

player_x            dw MARIO_START_X
player_x_frac       db 0
player_y            dw MARIO_START_Y
player_y_frac       db 0
player_prev_feet    dw MARIO_START_Y + 16
player_vx           dw 0
player_vy           dw 0
grounded            db 0
was_grounded        db 0
facing_dir          db 1
power_state         db 0
jump_hold_cnt       db 0
jump_can_cut        db 0
invuln_timer        db 0
stomp_combo         db 0
mario_anim          db 0
anim_tick           db 0
land_timer          db 0

camera_x            dw 0

hit_row             dw 0
hit_col             dw 0

draw_x              dw 0
draw_y              dw 0
vis_col_start       dw 0
vis_col_end         dw 0
cur_row             dw 0
cur_col             dw 0

work_level_map      times (MAP_COLS * MAP_ROWS) db 0
enemies             times (MAX_ENEMIES * ENEMY_STRUCT_SZ) db 0
