; =========================================================================
; player.asm - Mario movement, physics, tile resolution and camera
; Included from main.asm. No ORG in this file.
; =========================================================================

; Name: update_player
; Purpose: Read input, integrate Mario motion, and handle level transitions.
; Inputs: Keyboard state, current player state, and tile map.
; Outputs: Updates position, previous feet, animation, and game state.
; Registers changed: None.
update_player:
    push ax
    push bx
    push cx
    push dx
    call get_mario_height
    mov ax, [player_y]
    add ax, bx
    mov [player_prev_feet], ax

    ; Decrement invulnerability timer
    cmp byte [invuln_timer], 0
    je .chk_input
    dec byte [invuln_timer]

.chk_input:
    mov al, [grounded]
    mov [was_grounded], al

    ; Determine max speed & accel
    mov bx, MAX_VX_WALK
    mov cx, ACCEL_WALK
    cmp byte [key_shift], 1
    jne .chk_air_accel
    mov bx, MAX_VX_RUN
    mov cx, ACCEL_RUN
.chk_air_accel:
    cmp byte [grounded], 1
    je .horiz_input
    mov cx, ACCEL_AIR

.horiz_input:
    cmp byte [key_right], 1
    jne .chk_left
    mov byte [facing_dir], 1
    cmp word [player_vx], 0
    jge .accel_right
    ; Skidding on ground
    cmp byte [grounded], 1
    jne .accel_right
    add word [player_vx], SKID_DECEL
    jmp .clamp_vx
.accel_right:
    add [player_vx], cx
    jmp .clamp_vx

.chk_left:
    cmp byte [key_left], 1
    jne .apply_friction
    mov byte [facing_dir], -1
    cmp word [player_vx], 0
    jle .accel_left
    cmp byte [grounded], 1
    jne .accel_left
    sub word [player_vx], SKID_DECEL
    jmp .clamp_vx
.accel_left:
    sub [player_vx], cx
    jmp .clamp_vx

.apply_friction:
    mov dx, FRICTION_GND
    cmp byte [grounded], 1
    je .do_fric
    mov dx, DRAG_AIR
.do_fric:
    mov ax, [player_vx]
    or ax, ax
    jz .clamp_vx
    js .fric_neg
    sub ax, dx
    jns .store_fric
    xor ax, ax
    jmp .store_fric
.fric_neg:
    add ax, dx
    js .store_fric
    xor ax, ax
.store_fric:
    mov [player_vx], ax

.clamp_vx:
    mov ax, [player_vx]
    cmp ax, bx
    jle .chk_min_vx
    mov [player_vx], bx
    jmp .apply_x
.chk_min_vx:
    neg bx
    cmp ax, bx
    jge .apply_x
    mov [player_vx], bx

.apply_x:
    mov ax, [player_vx]
    add [player_x_frac], al
    mov al, ah
    cbw
    adc [player_x], ax

    ; Clamp to camera left edge and world right edge
    mov ax, [camera_x]
    cmp [player_x], ax
    jge .chk_world_r
    mov [player_x], ax
    mov byte [player_x_frac], 0
    mov word [player_vx], 0
.chk_world_r:
    cmp word [player_x], WORLD_W - 16
    jle .resolve_x
    mov word [player_x], WORLD_W - 16
    mov byte [player_x_frac], 0
    mov word [player_vx], 0

.resolve_x:
    call resolve_player_x

    ; Consume the release once, even if Space was pressed again before this tick.
    xor al, al
    xchg al, [edge_space_release]

    ; Jump initiation
    cmp byte [edge_space], 1
    jne .jump_hold
    mov byte [edge_space], 0
    cmp byte [grounded], 1
    jne .jump_hold

    mov byte [grounded], 0
    mov byte [jump_hold_cnt], JUMP_HOLD_MAX
    mov byte [jump_can_cut], 1
    mov word [player_vy], JUMP_VEL_WALK
    mov ax, [player_vx]
    or ax, ax
    jns .abs_vx
    neg ax
.abs_vx:
    cmp ax, MAX_VX_WALK
    jle .initial_jump
    mov word [player_vy], JUMP_VEL_RUN
.initial_jump:
    ; A tap can set the press edge and release Space between game ticks.
    cmp byte [key_space], 0
    je .jump_released
    jmp .gravity

.jump_hold:
    or al, al
    jnz .jump_released
    cmp byte [key_space], 1
    jne .jump_released
    cmp byte [jump_hold_cnt], 0
    je .gravity
    cmp word [player_vy], 0
    jge .cancel_hold
    dec byte [jump_hold_cnt]
    add word [player_vy], GRAV_HOLD
    jmp .clamp_vy
.jump_released:
    cmp byte [jump_can_cut], 0
    je .gravity
    cmp word [player_vy], JUMP_CUTOFF
    jge .cancel_hold
    mov word [player_vy], JUMP_CUTOFF
    mov byte [jump_can_cut], 0
    mov byte [jump_hold_cnt], 0
    jmp .clamp_vy
.cancel_hold:
    mov byte [jump_can_cut], 0
    mov byte [jump_hold_cnt], 0

.gravity:
    add word [player_vy], GRAV_NORMAL

.clamp_vy:
    cmp word [player_vy], MAX_VY_FALL
    jle .apply_y
    mov word [player_vy], MAX_VY_FALL

.apply_y:
    mov ax, [player_vy]
    add [player_y_frac], al
    mov al, ah
    cbw
    adc [player_y], ax

    call resolve_player_y

    ; Pit death check
    cmp word [player_y], PIT_DEATH_Y
    jl .chk_flagpole
    call start_pit_death
    jmp .done

.chk_flagpole:
    mov ax, [player_x]
    add ax, 12
    cmp ax, FLAGPOLE_X
    jl .anim_update

    ; Convert feet Y to a tile row and clamp to the pole's scoring zones.
    call get_mario_height
    add bx, [player_y]
    cmp bx, 2 * TILE_SIZE
    jge .check_bottom_zone
    mov bx, 2 * TILE_SIZE
.check_bottom_zone:
    cmp bx, 9 * TILE_SIZE
    jl .score_flag
    mov bx, 8 * TILE_SIZE
.score_flag:
    mov cl, 4
    shr bx, cl
    sub bx, 2
    shl bx, 1
    mov ax, [flag_bonus_table + bx]
    mov [flag_bonus], ax
    push ax
    call add_score

    mov ax, [game_seconds]
    mov [finish_time_left], ax
    mov ax, [score_lo]
    mov [finish_score_lo], ax
    mov ax, [score_hi]
    mov [finish_score_hi], ax

    mov word [player_x], FLAGPOLE_X - 8
    mov word [player_vx], 0
    mov word [player_vy], 0
    mov byte [flag_phase], 0
    mov byte [game_state], ST_FLAGSLIDE
    jmp .done

.anim_update:
    cmp byte [grounded], 1
    jne .done
    cmp word [player_vx], 0
    jne .walk_anim
    mov byte [mario_anim], 0
    mov byte [anim_tick], 0
    jmp .done
.walk_anim:
    inc byte [anim_tick]
    mov al, 4
    cmp byte [key_shift], 1
    jne .chk_atick
    mov al, 2
.chk_atick:
    cmp [anim_tick], al
    jb .done
    mov byte [anim_tick], 0
    xor byte [mario_anim], 1
.done:
    pop dx
    pop cx
    pop bx
    pop ax
    ret

; Name: update_camera
; Purpose: Scroll right as Mario moves past screen X=160.
; Inputs: player_x and camera_x.
; Outputs: Updates camera_x within the world bounds.
; Registers changed: None.
update_camera:
    push ax
    mov ax, [player_x]
    sub ax, 160
    cmp ax, [camera_x]
    jle .done
    cmp ax, MAX_CAMERA_X
    jle .set_cam
    mov ax, MAX_CAMERA_X
.set_cam:
    mov [camera_x], ax
.done:
    pop ax
    ret
