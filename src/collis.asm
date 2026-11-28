; =========================================================================
; collis.asm - Tile queries, hitbox helpers and block hit triggers
; Included from main.asm. No ORG in this file.
; =========================================================================

; Name: get_mario_height
; Purpose: Return the player hitbox height.
; Inputs: power_state.
; Outputs: BX = 16 for small Mario or 32 for Super Mario.
; Registers changed: BX.
get_mario_height:
    mov bx, 16
    cmp byte [power_state], 1
    jne .done
    mov bx, 32
.done:
    ret

; Name: get_tile_at_pixel
; Purpose: Look up the map tile at a signed world pixel position.
; Inputs: Words [BP+4] = px and [BP+6] = py.
; Outputs: AX = tile ID, hit_row/hit_col = indices, RET 4 removes arguments.
; Registers changed: AX.
get_tile_at_pixel:
    push bp
    mov bp, sp
    push bx
    push cx
    push dx
    mov ax, [bp + 4]
    mov dx, [bp + 6]

    cmp ax, 0
    jl .empty
    cmp ax, WORLD_W
    jge .empty
    cmp dx, 0
    jl .empty
    cmp dx, PLAY_BOTTOM_Y
    jge .empty

    mov cl, 4
    shr ax, cl
    mov [hit_col], ax

    mov ax, dx
    shr ax, cl
    mov [hit_row], ax

    mov bx, MAP_COLS
    mul bx
    add ax, [hit_col]
    mov bx, work_level_map
    add bx, ax
    mov al, [bx]
    jmp .done

.empty:
    mov word [hit_row], 0
    mov word [hit_col], 0
    xor al, al

.done:
    xor ah, ah
    pop dx
    pop cx
    pop bx
    pop bp
    ret 4

; Name: is_tile_solid
; Purpose: Identify tiles that block movement.
; Inputs: AL = tile ID.
; Outputs: CF = 1 for solid tiles or 0 for passable tiles.
; Registers changed: None.
is_tile_solid:
    cmp al, T_EMPTY
    je .not_solid
    cmp al, T_COIN
    je .not_solid
    cmp al, T_POLE
    je .not_solid
    cmp al, T_POLE_TOP
    je .not_solid
    stc
    ret
.not_solid:
    clc
    ret

; Name: collect_coin_tile
; Purpose: Remove a coin tile and credit the coin and points.
; Inputs: hit_row and hit_col identify the coin tile.
; Outputs: Clears the tile and awards one coin and 200 points.
; Registers changed: None.
collect_coin_tile:
    push ax
    push bx
    push dx
    mov ax, [hit_row]
    mov bx, MAP_COLS
    mul bx
    add ax, [hit_col]
    mov bx, work_level_map
    add bx, ax
    mov byte [bx], T_EMPTY
    call award_coin
    mov ax, 200
    push ax
    call add_score
    pop dx
    pop bx
    pop ax
    ret

; Name: resolve_player_x
; Purpose: Check Mario’s horizontal hitbox samples against the map.
; Inputs: Current position, velocity, and power state.
; Outputs: Clamps position at solid tiles and collects overlapping coins.
; Registers changed: None.
resolve_player_x:
    push ax
    push bx
    push cx
    push dx
    push si
    call get_mario_height
    ; Check left edge (x+2) and right edge (x+13) at top+4, mid, bottom-3
    mov cx, 3
    mov si, 4                   ; y offset 1: top + 4
.y_sample:
    mov dx, [player_y]
    add dx, si
    cmp dx, 0
    jl .next_sample

    ; Right probe (x + 13)
    mov ax, [player_x]
    add ax, 13
    push dx
    push ax
    call get_tile_at_pixel
    cmp al, T_COIN
    jne .chk_r_solid
    call collect_coin_tile
    jmp .chk_l_probe
.chk_r_solid:
    call is_tile_solid
    jnc .chk_l_probe
    mov ax, [hit_col]
    push cx
    mov cl, 4
    shl ax, cl
    pop cx
    sub ax, 14
    mov [player_x], ax
    mov byte [player_x_frac], 0
    mov word [player_vx], 0

.chk_l_probe:
    mov ax, [player_x]
    add ax, 2
    push dx
    push ax
    call get_tile_at_pixel
    cmp al, T_COIN
    jne .chk_l_solid
    call collect_coin_tile
    jmp .next_sample
.chk_l_solid:
    call is_tile_solid
    jnc .next_sample
    mov ax, [hit_col]
    inc ax
    push cx
    mov cl, 4
    shl ax, cl
    pop cx
    sub ax, 2
    mov [player_x], ax
    mov byte [player_x_frac], 0
    mov word [player_vx], 0

.next_sample:
    cmp cx, 3
    jne .sample_bot
    mov si, bx
    shr si, 1                   ; mid height
    jmp .loop_end
.sample_bot:
    mov si, bx
    sub si, 3                   ; bottom - 3
.loop_end:
    dec cx
    jnz .y_sample
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret

; Name: resolve_player_y
; Purpose: Resolve Mario’s ground and ceiling collisions.
; Inputs: Current position, velocity, and power state.
; Outputs: Adjusts position, velocity, and grounded state, and handles tile hits.
; Registers changed: None.
resolve_player_y:
    push ax
    push bx
    push cx
    push dx
    call get_mario_height
    cmp word [player_vy], 0
    jl .moving_up

    ; Moving down / grounded check
    mov byte [grounded], 0
    mov dx, [player_y]
    add dx, bx

    mov ax, [player_x]
    add ax, 3
    push dx
    push ax
    call get_tile_at_pixel
    cmp al, T_COIN
    jne .chk_fl_solid
    call collect_coin_tile
    jmp .chk_fr
.chk_fl_solid:
    call is_tile_solid
    jc .land_on_tile

.chk_fr:
    mov dx, [player_y]
    add dx, bx
    mov ax, [player_x]
    add ax, 12
    push dx
    push ax
    call get_tile_at_pixel
    cmp al, T_COIN
    jne .chk_fr_solid
    call collect_coin_tile
    jmp .done
.chk_fr_solid:
    call is_tile_solid
    jnc .done

.land_on_tile:
    mov ax, [hit_row]
    mov cl, 4
    shl ax, cl
    sub ax, bx
    mov [player_y], ax
    mov byte [player_y_frac], 0
    mov word [player_vy], 0
    mov byte [grounded], 1
    mov byte [stomp_combo], 0
    jmp .done

.moving_up:
    mov dx, [player_y]
    cmp dx, 0
    jl .done

    ; Center head probe first for clean block hits
    mov ax, [player_x]
    add ax, 8
    push dx
    push ax
    call get_tile_at_pixel
    cmp al, T_COIN
    jne .chk_hc_solid
    call collect_coin_tile
    jmp .chk_hl
.chk_hc_solid:
    call is_tile_solid
    jc .hit_ceiling

.chk_hl:
    mov dx, [player_y]
    mov ax, [player_x]
    add ax, 3
    push dx
    push ax
    call get_tile_at_pixel
    cmp al, T_COIN
    jne .chk_hl_solid
    call collect_coin_tile
    jmp .chk_hr
.chk_hl_solid:
    call is_tile_solid
    jc .hit_ceiling

.chk_hr:
    mov dx, [player_y]
    mov ax, [player_x]
    add ax, 12
    push dx
    push ax
    call get_tile_at_pixel
    cmp al, T_COIN
    jne .chk_hr_solid
    call collect_coin_tile
    jmp .done
.chk_hr_solid:
    call is_tile_solid
    jnc .done

.hit_ceiling:
    push ax
    mov ax, [hit_row]
    inc ax
    mov cl, 4
    shl ax, cl
    mov [player_y], ax
    mov byte [player_y_frac], 0
    mov word [player_vy], 0
    mov byte [jump_hold_cnt], 0
    mov byte [jump_can_cut], 0
    pop ax
    call trigger_block_hit
.done:
    pop dx
    pop cx
    pop bx
    pop ax
    ret

; Name: trigger_block_hit
; Purpose: Apply the result of striking a block from below.
; Inputs: AL = tile ID, hit_row and hit_col identify the tile.
; Outputs: Updates the tile and can award coins or spawn a mushroom or debris.
; Registers changed: None.
trigger_block_hit:
    push ax
    push bx
    push cx
    push dx

    cmp al, T_QBLOCK_COIN
    je .q_coin
    cmp al, T_QBLOCK_MUSH
    je .q_mush
    cmp al, T_BRICK
    je .brick
    jmp .done

.q_coin:
    call .set_used
    call award_coin
    mov ax, 200
    push ax
    call add_score

    mov ax, [hit_col]
    mov cl, 4
    shl ax, cl
    mov [popup_coin_x], ax
    mov ax, [hit_row]
    dec ax
    shl ax, cl
    mov [popup_coin_y], ax
    mov byte [popup_coin_timer], 12
    jmp .done

.q_mush:
    call .set_used
    mov byte [mush_active], 1
    mov byte [mush_rise], 16
    mov ax, [hit_col]
    mov cl, 4
    shl ax, cl
    mov [mush_x], ax
    mov byte [mush_x_frac], 0
    mov ax, [hit_row]
    shl ax, cl
    mov [mush_y], ax
    mov byte [mush_y_frac], 0
    mov word [mush_vx], MUSH_SPEED
    mov word [mush_vy], 0
    jmp .done

.brick:
    cmp byte [power_state], 1
    jne .done
    ; Break brick when Super Mario
    mov ax, [hit_row]
    mov bx, MAP_COLS
    mul bx
    add ax, [hit_col]
    mov bx, work_level_map
    add bx, ax
    mov byte [bx], T_EMPTY

    mov ax, [hit_col]
    mov dx, [hit_row]
    call spawn_brick_debris
    mov ax, 50
    push ax
    call add_score
    jmp .done

; Name: .set_used
; Purpose: Replace the struck question block with a used tile.
; Inputs: hit_row and hit_col identify the tile.
; Outputs: Writes T_USED into the work map.
; Registers changed: AX, BX, DX.
.set_used:
    mov ax, [hit_row]
    mov bx, MAP_COLS
    mul bx
    add ax, [hit_col]
    mov bx, work_level_map
    add bx, ax
    mov byte [bx], T_USED
    ret

.done:
    pop dx
    pop cx
    pop bx
    pop ax
    ret
