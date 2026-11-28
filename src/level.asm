; =========================================================================
; LEVEL INITIALIZATION, MAP, OBJECT AND COMPLETION LOGIC
; Included from main.asm.
; =========================================================================
; TEAM OWNERSHIP (Project Guide): Mahad - Module 3 (level/map setup) and Module 14 (game-state transitions);
; Hassan - Module 12 (blocks/items and pickups).

; Name: reset_level_for_life
; Purpose: Restore the working level map for a fresh attempt.
; Inputs: Original map in DS, direction flag clear.
; Outputs: Copies the original map into the working map.
; Registers changed: None.
reset_level_for_life:
    push ax
    push cx
    push si
    push di
    push es
    push ds
    pop es
    mov si, orig_level_map
    mov di, work_level_map
    mov cx, (MAP_COLS * MAP_ROWS) / 2
    rep movsw

    pop es
    pop di
    pop si
    pop cx
    pop ax
    ret

; =========================================================================
; STATE UPDATES: TITLE, PAUSED, DYING, LIFELOST, FLAGSLIDE, WIN, GAMEOVER
; =========================================================================

; Name: update_win_state
; Purpose: Handle input on the level-complete screen.
; Inputs: Enter and Esc edge flags.
; Outputs: Returns to the title menu when either key is pressed.
; Registers changed: None.
update_win_state:
    cmp byte [edge_enter], 1
    je .to_menu
    cmp byte [edge_esc], 1
    je .to_menu
    ret
.to_menu:
    mov byte [edge_enter], 0
    mov byte [edge_esc], 0
    mov byte [game_state], ST_TITLE
    mov byte [menu_cursor], 0
    ret

orig_level_map:
times 60 db T_EMPTY
times 60 db T_EMPTY
times 60 db T_EMPTY
db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
db T_COIN,T_COIN,T_COIN,T_COIN,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,T_POLE_TOP,0,0,0,0

db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
db T_BRICK,T_BRICK,T_BRICK,0,0,0,0,0,0,0,0,0,0,0,0,0,T_COIN,0,0,0
db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,T_POLE,0,0,0,0

db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,T_COIN,T_COIN,T_COIN,T_COIN
db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,T_COIN,T_COIN,T_COIN,0,0
db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,T_POLE,0,0,0,0

db 0,0,0,0,0,0,T_QBLOCK_COIN,T_BRICK,T_BRICK,T_BRICK
db 0,0,0,0,T_QBLOCK_MUSH,0,0,0,0,0
db 0,0,0,0,0,0,0,0,T_QBLOCK_COIN,T_BRICK
db T_BRICK,T_BRICK,T_QBLOCK_MUSH,0,0,0,0,0,0,0
db 0,0,0,0,T_BRICK,T_BRICK,T_BRICK,T_QBLOCK_COIN,0,0
db 0,0,T_STONE,0,0,T_POLE,0,0,0,0

db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
db 0,0,0,0,T_PIPE_TL,T_PIPE_TR,0,0,0,0,0,0,0,0,0,0,0,0,0,0
db 0,0,0,0,0,0,0,0,0,0,0,T_STONE,T_STONE,0,0,T_POLE,0,0,0,0

db 0,0,0,0,0,0,0,0,0,0,T_PIPE_TL,T_PIPE_TR,0,0,0,0,0,0,0,0
db 0,0,0,0,T_PIPE_BL,T_PIPE_BR,0,0,0,0,0,0,0,0,0,0,0,0,0,0
db 0,T_PIPE_TL,T_PIPE_TR,0,0,0,T_COIN,T_COIN,T_COIN,0,T_STONE,T_STONE,T_STONE,0,0,T_POLE,0,0,0,0

db 0,0,0,0,0,0,0,0,0,0,T_PIPE_BL,T_PIPE_BR,0,0,0,0,0,0,0,0
db 0,0,0,0,T_PIPE_BL,T_PIPE_BR,0,0,0,0,0,0,0,0,0,0,0,0,0,0
db 0,T_PIPE_BL,T_PIPE_BR,0,0,0,0,0,0,T_STONE,T_STONE,T_STONE,T_STONE,0,0,T_STONE,0,0,0,0

db 1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,0,0,1
db 1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,0,0,0,1,1
db 1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1

db 2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,0,0,2
db 2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,0,0,0,2,2
db 2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2

; =========================================================================
; INITIAL ENEMY PLACEMENTS (5 GOOMBAS + 2 KOOPAS = 7 ACTIVE ENEMIES)
; =========================================================================
orig_enemies:
    db EN_GOOMBA,ES_WALK
    dw 208
    db 0
    dw 144
    db 0
    dw -GOOMBA_SPEED,0
    db 0,0,-1,0

    db EN_GOOMBA,ES_WALK
    dw 336
    db 0
    dw 144
    db 0
    dw -GOOMBA_SPEED,0
    db 0,2,-1,0

    db EN_KOOPA,ES_WALK
    dw 432
    db 0
    dw 144
    db 0
    dw -KOOPA_SPEED,0
    db 0,0,-1,0

    db EN_GOOMBA,ES_WALK
    dw 512
    db 0
    dw 144
    db 0
    dw -GOOMBA_SPEED,0
    db 0,4,-1,0

    db EN_GOOMBA,ES_WALK
    dw 624
    db 0
    dw 144
    db 0
    dw -GOOMBA_SPEED,0
    db 0,1,-1,0

    db EN_KOOPA,ES_WALK
    dw 704
    db 0
    dw 144
    db 0
    dw -KOOPA_SPEED,0
    db 0,3,-1,0

    db EN_GOOMBA,ES_WALK
    dw 752
    db 0
    dw 144
    db 0
    dw -GOOMBA_SPEED,0
    db 0,0,-1,0

    times 16 db 0
