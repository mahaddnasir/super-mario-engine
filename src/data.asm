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
; PALETTE SIZE
; -------------------------------------------------------------------------
PAL_TOTAL_COLORS equ 37

cloud_positions     dw 48,26,176,36,336,24,512,34,688,26,848,32
hill_positions      dw 16,224,480,736
bush_positions      dw 112,336,448,624,720

draw_x              dw 0
draw_y              dw 0
vis_col_start       dw 0
vis_col_end         dw 0
cur_row             dw 0
cur_col             dw 0

work_level_map      times (MAP_COLS * MAP_ROWS) db 0
