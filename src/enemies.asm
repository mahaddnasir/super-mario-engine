; =========================================================================
; enemies.asm - Enemy AI, shell physics and Mario-enemy collisions
; Included from main.asm. No ORG in this file.
; =========================================================================
; Struct offsets (16 bytes per enemy):
;   +0  db type       (EN_NONE, EN_GOOMBA, EN_KOOPA)
;   +1  db state      (ES_DEAD, ES_WALK, ES_FLAT, ES_SHELL_IDLE, ES_SHELL_MOVE)
;   +2  dw x
;   +4  db x_frac
;   +5  dw y
;   +7  db y_frac
;   +8  dw vx
;   +10 dw vy
;   +12 db state_timer
;   +13 db anim_phase
;   +14 db flags
;   +15 db kick_grace (remaining Mario-safe frames)

; Name: update_enemies
; Purpose: Advance enemy movement and resolve shell and player contact.
; Inputs: Enemy array, tile map, camera, and current and previous player positions.
; Outputs: Updates enemies and applies points, damage, or extra lives.
; Registers changed: None.
update_enemies:
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    mov si, enemies
    mov cx, MAX_ENEMIES

.loop:
    mov al, [si + 0]
    cmp al, EN_NONE
    jne .chk_dead
    jmp .next
.chk_dead:
    mov ah, [si + 1]
    cmp ah, ES_DEAD
    jne .chk_flat
    jmp .next

.chk_flat:
    ; Squished Goomba countdown
    cmp ah, ES_FLAT
    jne .chk_active_range
    dec byte [si + 12]
    jnz .next_bridge
    mov byte [si + 1], ES_DEAD
.next_bridge:
    jmp .next

.chk_active_range:
    ; Activate enemies within 360px of camera
    mov ax, [si + 2]
    mov bx, [camera_x]
    sub bx, 48
    cmp ax, bx
    jl .next_bridge
    add bx, 416
    cmp ax, bx
    jg .next_bridge

    ; Horizontal step (unless idle shell)
    cmp byte [si + 1], ES_SHELL_IDLE
    je .gravity

    mov ax, [si + 8]
    add [si + 4], al
    mov al, ah
    cbw
    adc [si + 2], ax

    ; World bounds
    cmp word [si + 2], 2
    jg .chk_r_bound
    mov word [si + 2], 2
    neg word [si + 8]
    jmp .gravity
.chk_r_bound:
    cmp word [si + 2], WORLD_W - 18
    jl .wall_check
    mov word [si + 2], WORLD_W - 18
    neg word [si + 8]
    jmp .gravity

.wall_check:
    mov ax, [si + 2]
    add ax, 14
    cmp word [si + 8], 0
    jg .probe_wall
    mov ax, [si + 2]
    add ax, 1
.probe_wall:
    mov dx, [si + 5]
    add dx, 8
    push dx
    push ax
    call get_tile_at_pixel
    call is_tile_solid
    jnc .check_ledge
    neg word [si + 8]
    jmp .gravity

.check_ledge:
    cmp byte [si + 0], EN_KOOPA
    jne .gravity
    cmp byte [si + 1], ES_WALK
    jne .gravity
    cmp word [si + 10], 0
    jne .gravity

    ; Probe under the leading foot before gravity can carry Koopa off the edge.
    mov dx, [si + 5]
    add dx, 16
    mov ax, [si + 2]
    add ax, 14
    cmp word [si + 8], 0
    jg .probe_ledge
    sub ax, 13
.probe_ledge:
    push dx
    push ax
    call get_tile_at_pixel
    call is_tile_solid
    jc .gravity
    neg word [si + 8]

.gravity:
    add word [si + 10], GRAV_NORMAL
    cmp word [si + 10], MAX_VY_FALL
    jle .apply_y
    mov word [si + 10], MAX_VY_FALL
.apply_y:
    mov ax, [si + 10]
    add [si + 7], al
    mov al, ah
    cbw
    adc [si + 5], ax

    ; Floor check
    mov dx, [si + 5]
    add dx, 16
    mov ax, [si + 2]
    add ax, 4
    push dx
    push ax
    call get_tile_at_pixel
    call is_tile_solid
    jc .land
    mov dx, [si + 5]
    add dx, 16
    mov ax, [si + 2]
    add ax, 11
    push dx
    push ax
    call get_tile_at_pixel
    call is_tile_solid
    jnc .pit_check

.land:
    mov ax, [si + 5]
    add ax, 16
    and ax, 0FFF0h
    sub ax, 16
    mov [si + 5], ax
    mov byte [si + 7], 0
    mov word [si + 10], 0

.pit_check:
    cmp word [si + 5], PIT_DEATH_Y
    jl .shell_vs_enemies
    mov byte [si + 1], ES_DEAD
    jmp .next

.shell_vs_enemies:
    cmp byte [si + 1], ES_SHELL_MOVE
    jne .mario_overlap

    push cx
    mov di, enemies
    mov cx, MAX_ENEMIES
.sh_loop:
    cmp di, si
    je .sh_next
    cmp byte [di + 0], EN_NONE
    je .sh_next
    cmp byte [di + 1], ES_DEAD
    je .sh_next
    cmp byte [di + 1], ES_FLAT
    je .sh_next

    ; AABB overlap between shell (SI) and target (DI)
    mov ax, [si + 2]
    add ax, 14
    cmp ax, [di + 2]
    jl .sh_next
    mov ax, [di + 2]
    add ax, 14
    cmp ax, [si + 2]
    jl .sh_next
    mov ax, [si + 5]
    add ax, 14
    cmp ax, [di + 5]
    jl .sh_next
    mov ax, [di + 5]
    add ax, 14
    cmp ax, [si + 5]
    jl .sh_next

    mov byte [di + 1], ES_DEAD
    mov ax, 500
    push ax
    call add_score
.sh_next:
    add di, ENEMY_STRUCT_SZ
    loop .sh_loop
    pop cx

.mario_overlap:
    cmp byte [si + 1], ES_SHELL_MOVE
    jne .check_mario_state
    cmp byte [si + 15], 0
    je .check_mario_state
    dec byte [si + 15]
    jmp .next

.check_mario_state:
    cmp byte [game_state], ST_PLAYING
    jne .next

    ; Horizontal overlap: Mario [x+2..x+13] vs Enemy [x+2..x+13]
    mov ax, [player_x]
    add ax, 13
    mov bx, [si + 2]
    add bx, 2
    cmp ax, bx
    jl .next

    mov ax, [si + 2]
    add ax, 13
    mov bx, [player_x]
    add bx, 2
    cmp ax, bx
    jl .next

    ; Vertical overlap: Mario [y..y+h] vs Enemy [y+2..y+15]
    call get_mario_height
    mov ax, [player_y]
    add ax, bx
    mov dx, [si + 5]
    add dx, 2
    cmp ax, dx
    jl .next

    mov dx, [si + 5]
    add dx, 15
    cmp dx, [player_y]
    jl .next

    ; Idle shell kick check
    cmp byte [si + 1], ES_SHELL_IDLE
    jne .chk_stomp
    mov byte [si + 1], ES_SHELL_MOVE
    mov byte [si + 15], SHELL_KICK_GRACE
    mov ax, [si + 2]
    cmp ax, [player_x]
    jl .kick_left
    mov word [si + 8], SHELL_SPEED
    add word [si + 2], 4
    jmp .kick_score
.kick_left:
    mov word [si + 8], -SHELL_SPEED
    sub word [si + 2], 4
.kick_score:
    mov ax, 400
    push ax
    call add_score
    jmp .next

.chk_stomp:
    ; A downward overlap is a stomp if the prior feet were at or above
    ; the enemy's midpoint, even if the new feet moved below it.
    cmp word [player_vy], 0
    jle .hurt_mario
    mov dx, [si + 5]
    add dx, 8
    cmp [player_prev_feet], dx
    jg .hurt_mario

    ; Bounce Mario
    mov word [player_vy], -0300h
    mov byte [jump_hold_cnt], 0
    mov byte [jump_can_cut], 0
    mov byte [grounded], 0
    call .award_stomp_combo

    cmp byte [si + 0], EN_GOOMBA
    je .stomp_goomba
    ; Koopa -> idle shell
    mov byte [si + 1], ES_SHELL_IDLE
    mov word [si + 8], 0
    jmp .next

.stomp_goomba:
    mov byte [si + 1], ES_FLAT
    mov byte [si + 12], 14
    mov word [si + 8], 0
    jmp .next

.hurt_mario:
    cmp byte [invuln_timer], 0
    jne .next
    cmp byte [power_state], 1
    jne .kill_mario
    ; Shrink Super Mario
    mov byte [power_state], 0
    mov byte [invuln_timer], 2 * FPS_HZ
    add word [player_y], 16
    jmp .next

.kill_mario:
    call start_player_death
    jmp .done

.next:
    add si, ENEMY_STRUCT_SZ
    dec cx
    jz .done
    jmp .loop
.done:
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret

; Name: .award_stomp_combo
; Purpose: Credit the next stomp in the current airborne combo.
; Inputs: stomp_combo.
; Outputs: Advances the combo through ten stomps, then awards extra lives.
; Registers changed: AX.
.award_stomp_combo:
    push bx
    xor bx, bx
    mov bl, [stomp_combo]
    cmp bl, 10
    jae .combo_life
    shl bx, 1
    mov ax, [stomp_table + bx]
    push ax
    call add_score
    inc byte [stomp_combo]
    jmp .combo_done
.combo_life:
    call award_extra_life
.combo_done:
    pop bx
    ret
