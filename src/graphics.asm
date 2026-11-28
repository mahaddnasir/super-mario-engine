; =========================================================================
; graphics.asm - Off-screen VGA Mode 13h rendering engine
; Included from main.asm. No ORG in this file.
; =========================================================================

; Name: render_world_scene
; Purpose: Draw the scenery, tiles, actors, and effects for the current frame.
; Inputs: World state, camera, and buffer_seg.
; Outputs: Draws the playfield in the off-screen frame.
; Registers changed: None.
render_world_scene:
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    push es

    ; Fill sky (rows 16..191) and bottom border (rows 192..199)
    mov ax, [buffer_seg]
    mov es, ax
    mov di, 16 * 320
    mov ax, 2020h
    mov cx, (176 * 320) / 2
    rep stosw

    mov di, 192 * 320
    mov ax, 1F1Fh
    mov cx, (8 * 320) / 2
    rep stosw

    ; Visible Tile Map
    mov ax, [camera_x]
    mov cl, 4
    shr ax, cl
    mov [vis_col_start], ax
    add ax, 21
    cmp ax, MAP_COLS
    jle .set_end_col
    mov ax, MAP_COLS
.set_end_col:
    mov [vis_col_end], ax

    mov word [cur_row], 0
.t_row_loop:
    cmp word [cur_row], MAP_ROWS
    jge .after_tiles

    mov ax, [vis_col_start]
    mov [cur_col], ax
.t_col_loop:
    mov ax, [cur_col]
    cmp ax, [vis_col_end]
    jge .t_next_row

    ; Index = cur_row * 60 + cur_col
    mov ax, [cur_row]
    mov bx, MAP_COLS
    mul bx
    add ax, [cur_col]
    mov si, work_level_map
    add si, ax
    mov al, [si]
    or al, al
    jz .t_next_col

    call .select_tile_sprite
    or si, si
    jz .t_next_col

    mov ax, [cur_col]
    mov cl, 4
    shl ax, cl
    sub ax, [camera_x]
    mov [draw_x], ax

    mov ax, [cur_row]
    shl ax, cl
    mov [draw_y], ax

    DRAW_SPRITE 0

.t_next_col:
    inc word [cur_col]
    jmp .t_col_loop
.t_next_row:
    inc word [cur_row]
    jmp .t_row_loop

.after_tiles:

.skip_mario:
    pop es
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret

; Name: .select_tile_sprite
; Purpose: Choose the sprite for a tile and animation frame.
; Inputs: AL = tile ID, global_frame selects animated variants.
; Outputs: SI = sprite offset or 0 when the tile has no sprite.
; Registers changed: AH, SI.
.select_tile_sprite:
    xor si, si
    cmp al, T_GROUND_TOP
    jne .t2
    mov si, spr_ground_top
    ret
.t2:
    cmp al, T_GROUND_DEEP
    jne .t3
    mov si, spr_ground_deep
    ret
.t3:
    cmp al, T_BRICK
    jne .t4
    mov si, spr_brick
    ret
.t4:
    cmp al, T_QBLOCK_COIN
    je .tq
    cmp al, T_QBLOCK_MUSH
    jne .t6
.tq:
    mov ah, [global_frame]
    and ah, 18h
    cmp ah, 08h
    je .tq1
    cmp ah, 10h
    je .tq2
    mov si, spr_qblock_0
    ret
.tq1:
    mov si, spr_qblock_1
    ret
.tq2:
    mov si, spr_qblock_2
    ret
.t6:
    cmp al, T_USED
    jne .t7
    mov si, spr_used_block
    ret
.t7:
    cmp al, T_PIPE_TL
    jne .t8
    mov si, spr_pipe_tl
    ret
.t8:
    cmp al, T_PIPE_TR
    jne .t9
    mov si, spr_pipe_tr
    ret
.t9:
    cmp al, T_PIPE_BL
    jne .t10
    mov si, spr_pipe_bl
    ret
.t10:
    cmp al, T_PIPE_BR
    jne .t11
    mov si, spr_pipe_br
    ret
.t11:
    cmp al, T_STONE
    jne .t12
    mov si, spr_stone
    ret
.t12:
    cmp al, T_POLE_TOP
    jne .t13
    mov si, spr_pole_top
    ret
.t13:
    cmp al, T_POLE
    jne .t14
    mov si, spr_pole
    ret
.t14:
    cmp al, T_COIN
    jne .tdone
    mov ah, [global_frame]
    and ah, 0Ch
    cmp ah, 04h
    je .tc1
    cmp ah, 08h
    je .tc2
    mov si, spr_coin_0
    ret
.tc1:
    mov si, spr_coin_1
    ret
.tc2:
    mov si, spr_coin_2
.tdone:
    ret
