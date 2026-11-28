; =========================================================================
; graphics.asm - Off-screen VGA Mode 13h rendering engine
; Included from main.asm. No ORG in this file.
; =========================================================================

; Name: blit_buffer
; Purpose: Copy the complete off-screen frame to VGA memory.
; Inputs: buffer_seg and clear direction flag.
; Outputs: Writes the 320x200 frame to A000h:0000h.
; Registers changed: None.
blit_buffer:
    push ax
    push ds
    push es
    push si
    push di
    push cx

    mov ax, 0A000h
    mov es, ax
    mov ax, [buffer_seg]
    mov ds, ax
    xor si, si
    xor di, di
    mov cx, 32000
    rep movsw

    pop cx
    pop di
    pop si
    pop es
    pop ds
    pop ax
    ret

; Name: fill_rect
; Purpose: Fill a clipped rectangle in the off-screen frame.
; Inputs: Word arguments [BP+4..12] = x, y, width, height, color.
; Outputs: Draws the visible area and removes five arguments (RET 10).
; Registers changed: None.
fill_rect:
    push bp
    mov bp, sp
    push ax
    push bx
    push cx
    push dx
    push di
    push es
    mov ax, [bp + 4]
    mov bx, [bp + 6]
    mov cx, [bp + 8]
    mov dx, [bp + 10]

    or cx, cx
    jle .done
    or dx, dx
    jle .done

    ; Clip top
    cmp bx, 0
    jge .chk_bot
    add dx, bx
    jle .done
    xor bx, bx
.chk_bot:
    mov di, SCREEN_H
    sub di, bx
    jle .done
    cmp dx, di
    jle .chk_left
    mov dx, di

.chk_left:
    cmp ax, 0
    jge .chk_right
    add cx, ax
    jle .done
    xor ax, ax
.chk_right:
    mov di, SCREEN_W
    sub di, ax
    jle .done
    cmp cx, di
    jle .draw
    mov cx, di

.draw:
    push ax
    mov ax, [buffer_seg]
    mov es, ax
    mov ax, bx
    mov di, 320
    push dx
    mul di
    pop dx
    pop di
    add di, ax

    mov al, [bp + 12]
    mov bx, 320
    sub bx, cx

.yloop:
    push cx
    rep stosb
    pop cx
    add di, bx
    dec dx
    jnz .yloop

.done:
    pop es
    pop di
    pop dx
    pop cx
    pop bx
    pop ax
    pop bp
    ret 10

; Name: draw_framed_panel
; Purpose: Draw a filled panel with a two-color border.
; Inputs: AX = x, BX = y, CX = width, DX = height.
; Outputs: Draws the panel in the off-screen frame.
; Registers changed: None.
draw_framed_panel:
    push ax
    push bx
    push cx
    push dx

    ; Dark interior
    FILL_RECT 33

    ; Outer white border
    push ax
    push bx
    push cx
    push dx
    mov dx, 1
    FILL_RECT 8              ; Top
    pop dx
    pop cx
    pop bx
    pop ax

    push ax
    push bx
    push cx
    push dx
    add bx, dx
    dec bx
    mov dx, 1
    FILL_RECT 8              ; Bottom
    pop dx
    pop cx
    pop bx
    pop ax

    push ax
    push bx
    push cx
    push dx
    mov cx, 1
    FILL_RECT 8              ; Left
    pop dx
    pop cx
    pop bx
    pop ax

    push ax
    push bx
    push cx
    push dx
    add ax, cx
    dec ax
    mov cx, 1
    FILL_RECT 8              ; Right
    pop dx
    pop cx
    pop bx
    pop ax

    ; Inner gold accent border
    inc ax
    inc bx
    sub cx, 2
    sub dx, 2

    push ax
    push bx
    push cx
    push dx
    mov dx, 1
    FILL_RECT 17
    pop dx
    pop cx
    pop bx
    pop ax

    push ax
    push bx
    push cx
    push dx
    add bx, dx
    dec bx
    mov dx, 1
    FILL_RECT 17
    pop dx
    pop cx
    pop bx
    pop ax

    push ax
    push bx
    push cx
    push dx
    mov cx, 1
    FILL_RECT 17
    pop dx
    pop cx
    pop bx
    pop ax

    add ax, cx
    dec ax
    mov cx, 1
    FILL_RECT 17

    pop dx
    pop cx
    pop bx
    pop ax
    ret

; Name: print_at_color
; Purpose: Draw zero-terminated text with the BIOS 8x8 font.
; Inputs: DH = row, DL = column, BL = color, DS:SI = string.
; Outputs: Draws text in the off-screen frame.
; Registers changed: None.
print_at_color:
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    push es

    mov [text_color], bl
    xor ax, ax
    mov al, dl
    mov cl, 3
    shl ax, cl
    mov [text_x], ax

    xor ax, ax
    mov al, dh
    shl ax, cl
    mov [text_y], ax

    mov ax, [buffer_seg]
    mov es, ax

.char_loop:
    lodsb
    or al, al
    jz .done

    ; Glyph offset in BIOS 8x8 font: char * 8
    xor ah, ah
    mov cl, 3
    shl ax, cl
    mov bx, [font_off]
    add bx, ax

    ; Destination offset in buffer_seg
    mov ax, [text_y]
    mov di, 320
    mul di
    add ax, [text_x]
    mov di, ax

    mov byte [text_rows], 8
.row_loop:
    push ds
    mov ax, [font_seg]
    mov ds, ax
    mov dl, [bx]
    pop ds

    mov al, [text_color]
    mov cx, 8
.bit_loop:
    shl dl, 1
    jnc .skip_px
    mov [es:di], al
.skip_px:
    inc di
    loop .bit_loop

    add di, 312
    inc bx
    dec byte [text_rows]
    jnz .row_loop

    add word [text_x], 8
    jmp .char_loop

.done:
    pop es
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret

; Name: print_shadowed
; Purpose: Draw zero-terminated text with a one-pixel drop shadow.
; Inputs: DH = row, DL = column, BL = color, DS:SI = string.
; Outputs: Draws the shadow and text in the off-screen frame.
; Registers changed: None.
print_shadowed:
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    push es

    ; Draw black drop shadow offset +1,+1
    mov byte [text_color], 4
    xor ax, ax
    mov al, dl
    mov cl, 3
    shl ax, cl
    inc ax
    mov [text_x], ax

    xor ax, ax
    mov al, dh
    shl ax, cl
    inc ax
    mov [text_y], ax

    push si
    push bx
    push dx
    call .render_raw
    pop dx
    pop bx
    pop si

    pop es
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    call print_at_color
    ret

; Name: .render_raw
; Purpose: Draw the text shadow at pixel coordinates.
; Inputs: DS:SI = string, text_x, text_y, and text_color.
; Outputs: Draws glyphs in the off-screen frame and advances text_x.
; Registers changed: AX, BX, CX, DX, SI, DI, ES.
.render_raw:
    mov ax, [buffer_seg]
    mov es, ax
.r_char:
    lodsb
    or al, al
    jz .r_done
    xor ah, ah
    mov cl, 3
    shl ax, cl
    mov bx, [font_off]
    add bx, ax

    mov ax, [text_y]
    mov di, 320
    mul di
    add ax, [text_x]
    mov di, ax

    mov byte [text_rows], 8
.r_row:
    push ds
    mov ax, [font_seg]
    mov ds, ax
    mov dl, [bx]
    pop ds
    mov al, [text_color]
    mov cx, 8
.r_bit:
    shl dl, 1
    jnc .r_skip
    mov [es:di], al
.r_skip:
    inc di
    loop .r_bit
    add di, 312
    inc bx
    dec byte [text_rows]
    jnz .r_row
    add word [text_x], 8
    jmp .r_char
.r_done:
    ret

; Name: blit_sprite_clipped
; Purpose: Draw a clipped 16-pixel-wide sprite with color 0 transparent.
; Inputs: Words [BP+4..10] = x, y, DS-relative address, flags (flip=1, tall=2).
; Outputs: Draws 16 or 32 rows and removes four arguments (RET 8).
; Registers changed: None.
blit_sprite_clipped:
    push bp
    mov bp, sp
    sub sp, 4
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    push es

    ; Local words hold the height and current source row.
    mov word [bp - 2], 16
    test word [bp + 10], SPR_TALL
    jz .check_bounds
    mov word [bp - 2], 32

.check_bounds:
    ; Quick reject
    mov ax, [bp + 4]
    cmp ax, SCREEN_W
    jge .done
    add ax, 16
    cmp ax, 0
    jle .done

    mov ax, [bp + 6]
    cmp ax, SCREEN_H
    jge .done
    add ax, [bp - 2]
    cmp ax, 0
    jle .done

    mov ax, [buffer_seg]
    mov es, ax
    mov word [bp - 4], 0

.y_loop:
    mov ax, [bp - 4]
    cmp ax, [bp - 2]
    jge .done

    mov dx, [bp + 6]
    add dx, ax
    cmp dx, 0
    jl .next_y
    cmp dx, SCREEN_H
    jge .done

    ; DI = dx * 320 + draw_x
    push ax
    mov ax, dx
    mov di, 320
    mul di
    add ax, [bp + 4]
    mov di, ax
    pop ax

    ; SI = spr_ptr + spr_row_idx * 16
    mov cl, 4
    shl ax, cl
    mov si, [bp + 8]
    add si, ax
    test word [bp + 10], SPR_FLIP_X
    jz .x_setup
    add si, 15

.x_setup:
    mov bx, [bp + 4]
    mov cx, 16
.x_loop:
    mov al, [si]
    test word [bp + 10], SPR_FLIP_X
    jz .step_src
    dec si
    jmp .chk_clip
.step_src:
    inc si
.chk_clip:
    or al, al
    jz .next_x
    cmp bx, 0
    jl .next_x
    cmp bx, SCREEN_W
    jge .next_x
    mov [es:di], al
.next_x:
    inc di
    inc bx
    loop .x_loop

.next_y:
    inc word [bp - 4]
    jmp .y_loop

.done:
    pop es
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    mov sp, bp
    pop bp
    ret 8

; Name: draw_scenic_hill
; Purpose: Draw the four pieces of a backdrop hill.
; Inputs: draw_x = screen X of the hill left edge.
; Outputs: Draws a hill with base Y=160 and updates draw_y.
; Registers changed: None.
draw_scenic_hill:
    push ax
    push bx
    push si

    mov word [draw_y], 128
    mov si, spr_hill_tl
    DRAW_SPRITE 0

    add word [draw_x], 16
    mov si, spr_hill_tr
    DRAW_SPRITE 0

    sub word [draw_x], 16
    mov word [draw_y], 144
    mov si, spr_hill_bl
    DRAW_SPRITE 0

    add word [draw_x], 16
    mov si, spr_hill_br
    DRAW_SPRITE 0

    sub word [draw_x], 16
    pop si
    pop bx
    pop ax
    ret

; Name: draw_cloud_cluster
; Purpose: Draw the three tiles of a backdrop cloud.
; Inputs: draw_x and draw_y = screen coordinates of the left tile.
; Outputs: Draws the cloud in the off-screen frame.
; Registers changed: None.
draw_cloud_cluster:
    push ax
    push bx
    push si

    mov si, spr_cloud_l
    DRAW_SPRITE 0

    add word [draw_x], 16
    mov si, spr_cloud_m
    DRAW_SPRITE 0

    add word [draw_x], 16
    mov si, spr_cloud_r
    DRAW_SPRITE 0

    sub word [draw_x], 32
    pop si
    pop bx
    pop ax
    ret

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

    ; Clouds (parallax 0.5x)
    mov si, cloud_positions
    mov cx, 6
.cloud_loop:
    mov ax, [si]
    mov bx, [camera_x]
    shr bx, 1
    sub ax, bx
    mov [draw_x], ax
    mov ax, [si + 2]
    mov [draw_y], ax
    call draw_cloud_cluster
    add si, 4
    loop .cloud_loop

    ; Hills
    mov si, hill_positions
    mov cx, 4
.hill_loop:
    mov ax, [si]
    sub ax, [camera_x]
    mov [draw_x], ax
    call draw_scenic_hill
    add si, 2
    loop .hill_loop

    ; Bushes
    mov si, bush_positions
    mov cx, 5
.bush_loop:
    mov ax, [si]
    sub ax, [camera_x]
    mov [draw_x], ax
    mov word [draw_y], 144
    push si
    push cx
    mov si, spr_bush_l
    DRAW_SPRITE 0
    add word [draw_x], 16
    mov si, spr_bush_r
    DRAW_SPRITE 0
    pop cx
    pop si
    add si, 2
    loop .bush_loop

    ; End-of-level Castle at X = 912..959
    mov ax, 912
    sub ax, [camera_x]
    mov [draw_x], ax

    mov word [draw_y], 112
    mov si, spr_battlement
    DRAW_SPRITE 0
    add word [draw_x], 16
    DRAW_SPRITE 0
    add word [draw_x], 16
    DRAW_SPRITE 0

    sub word [draw_x], 32
    mov word [draw_y], 128
    mov si, spr_brick
    DRAW_SPRITE 0
    add word [draw_x], 16
    DRAW_SPRITE 0
    add word [draw_x], 16
    DRAW_SPRITE 0

    sub word [draw_x], 32
    mov word [draw_y], 144
    mov si, spr_brick
    DRAW_SPRITE 0
    add word [draw_x], 16
    mov si, spr_castle_door
    DRAW_SPRITE 0
    add word [draw_x], 16
    mov si, spr_brick
    DRAW_SPRITE 0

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
    ; Flagpole flag
    mov ax, FLAGPOLE_X - 8
    sub ax, [camera_x]
    mov [draw_x], ax
    mov ax, [flag_y]
    mov [draw_y], ax
    mov si, spr_flag
    DRAW_SPRITE 0

    ; Mushroom power-up
    cmp byte [mush_active], 0
    je .draw_popup_coin
    mov ax, [mush_x]
    sub ax, [camera_x]
    mov [draw_x], ax
    mov ax, [mush_y]
    mov [draw_y], ax
    mov si, spr_mushroom
    DRAW_SPRITE 0

.draw_popup_coin:
    cmp byte [popup_coin_timer], 0
    je .draw_particles
    mov ax, [popup_coin_x]
    sub ax, [camera_x]
    mov [draw_x], ax
    mov ax, [popup_coin_y]
    mov [draw_y], ax
    mov si, spr_coin_0
    DRAW_SPRITE 0

.draw_particles:
    mov si, particles
    mov cx, MAX_PARTICLES
.part_loop:
    cmp byte [si + 0], 0
    je .part_next
    mov ax, [si + 2]
    sub ax, [camera_x]
    mov bx, [si + 4]
    push cx
    push si
    mov cx, 4
    mov dx, 4
    FILL_RECT 22
    pop si
    pop cx
.part_next:
    add si, PARTICLE_SZ
    loop .part_loop

    ; Enemies
    mov si, enemies
    mov cx, MAX_ENEMIES
.en_loop:
    mov al, [si + 0]
    cmp al, EN_NONE
    jne .en_chk_dead
    jmp .en_next
.en_chk_dead:
    mov ah, [si + 1]
    cmp ah, ES_DEAD
    jne .en_alive
    jmp .en_next

.en_alive:
    mov bx, [si + 2]
    sub bx, [camera_x]
    mov [draw_x], bx
    mov bx, [si + 5]
    mov [draw_y], bx

    xor dx, dx
    cmp word [si + 8], 0
    jle .en_pick_spr
    mov dx, SPR_FLIP_X

.en_pick_spr:
    push si
    push cx
    cmp al, EN_GOOMBA
    je .en_goomba
    cmp ah, ES_SHELL_IDLE
    je .en_shell_idle
    cmp ah, ES_SHELL_MOVE
    je .en_shell_move
    test byte [global_frame], 04h
    jnz .en_koopa1
    mov si, spr_koopa_0
    jmp .en_blit
.en_koopa1:
    mov si, spr_koopa_1
    jmp .en_blit
.en_shell_idle:
    mov si, spr_koopa_shell
    jmp .en_blit
.en_shell_move:
    test byte [global_frame], 02h
    jnz .en_shell2
    mov si, spr_koopa_shell
    jmp .en_blit
.en_shell2:
    mov si, spr_koopa_shell2
    jmp .en_blit
.en_goomba:
    cmp ah, ES_FLAT
    jne .en_g_walk
    mov si, spr_goomba_flat
    jmp .en_blit
.en_g_walk:
    test byte [global_frame], 04h
    jnz .en_g1
    mov si, spr_goomba_0
    jmp .en_blit
.en_g1:
    mov si, spr_goomba_1
.en_blit:
    DRAW_SPRITE dx
    pop cx
    pop si

.en_next:
    add si, ENEMY_STRUCT_SZ
    dec cx
    jz .en_done
    jmp .en_loop
.en_done:

.draw_mario:
    cmp byte [invuln_timer], 0
    je .m_visible
    test byte [global_frame], 1
    jz .m_visible
    jmp .skip_mario
.m_visible:
    mov ax, [player_x]
    sub ax, [camera_x]
    mov [draw_x], ax
    mov ax, [player_y]
    mov [draw_y], ax

    xor dx, dx
    cmp byte [facing_dir], 1
    je .m_dir_ok
    mov dx, SPR_FLIP_X
.m_dir_ok:
    cmp byte [game_state], ST_DYING
    jne .m_alive
    mov si, spr_mario_s_die
    DRAW_SPRITE dx
    jmp .skip_mario

.m_alive:
    cmp byte [power_state], 1
    je .m_big

    cmp byte [grounded], 0
    jne .m_s_gnd
    mov si, spr_mario_s_jump
    jmp .m_blit
.m_s_gnd:
    cmp word [player_vx], 0
    jne .m_s_walk
    mov si, spr_mario_s_stand
    jmp .m_blit
.m_s_walk:
    cmp byte [mario_anim], 0
    jne .m_s_w2
    mov si, spr_mario_s_walk1
    jmp .m_blit
.m_s_w2:
    mov si, spr_mario_s_walk2
    jmp .m_blit

.m_big:
    or dx, SPR_TALL
    cmp byte [grounded], 0
    jne .m_b_gnd
    mov si, spr_mario_b_jump
    jmp .m_blit
.m_b_gnd:
    cmp word [player_vx], 0
    jne .m_b_walk
    mov si, spr_mario_b_stand
    jmp .m_blit
.m_b_walk:
    cmp byte [mario_anim], 0
    jne .m_b_w2
    mov si, spr_mario_b_walk1
    jmp .m_blit
.m_b_w2:
    mov si, spr_mario_b_walk2

.m_blit:
    DRAW_SPRITE dx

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

; Name: render_play_frame
; Purpose: Draw the playfield and HUD, then present them.
; Inputs: World state and HUD values.
; Outputs: Updates the visible VGA frame.
; Registers changed: None.
render_play_frame:
    call render_world_scene
    call draw_hud
    call blit_buffer
    ret

; Name: render_lifelost_screen
; Purpose: Show the current world and remaining lives between attempts.
; Inputs: World label and current HUD/lives values.
; Outputs: Draws and presents the life-lost screen.
; Registers changed: None.
render_lifelost_screen:
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    push es
    mov ax, [buffer_seg]
    mov es, ax
    xor di, di
    mov ax, 1F1Fh
    mov cx, 32000
    rep stosw

    call draw_hud

    mov dh, 10
    mov dl, 15
    mov bl, 8
    mov si, str_world_11
    call print_at_color

    mov word [draw_x], 132
    mov word [draw_y], 100
    mov si, spr_mario_s_stand
    DRAW_SPRITE 0

    mov dh, 13
    mov dl, 19
    mov bl, 8
    mov si, hud_val_x
    call print_at_color

    mov dh, 13
    mov dl, 21
    mov bl, 12
    xor ax, ax
    mov al, [lives]
    mov cx, 2
    call draw_uint_padded

    call blit_buffer
    pop es
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret
