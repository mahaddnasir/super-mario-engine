; =========================================================================
; keyboard.asm - keyboard IRQ1 install/restore, key IRQ, edge-key clear
; Included from main.asm. No code outside procedures, no ORG in this file.
; =========================================================================
; TEAM OWNERSHIP (Project Guide): Hassan - Module 7 (keyboard interrupt handler and key flags).

; Name: install_keyboard
; Purpose: Install the IRQ1 handler and save the original vector.
; Inputs: DS = program data segment.
; Outputs: Sets kb_installed and saves the former INT 09h vector.
; Registers changed: AX, BX, DX.
install_keyboard:
    push ds
    push es
    mov ax, 3509h
    int 21h
    mov [old_int09_off], bx
    mov [old_int09_seg], es

    cli
    push cs
    pop ds
    mov dx, key_irq
    mov ax, 2509h
    int 21h
    mov byte [kb_installed], 1
    sti
    pop es
    pop ds
    ret

; Name: restore_keyboard
; Purpose: Restore the previous IRQ1 handler if installed.
; Inputs: Saved INT 09h vector and kb_installed.
; Outputs: Restores the vector and clears kb_installed.
; Registers changed: AX, DX.
restore_keyboard:
    cmp byte [kb_installed], 0
    je .done
    push ds
    cli
    mov dx, [old_int09_off]
    mov ax, [old_int09_seg]
    mov ds, ax
    mov ax, 2509h
    int 21h
    sti
    pop ds
    mov byte [kb_installed], 0
.done:
    ret

; Name: key_irq
; Purpose: Read a keyboard scancode and update held and edge flags.
; Inputs: IRQ1 and the scancode on port 60h.
; Outputs: Updates key flags and acknowledges the interrupt.
; Registers changed: None.
key_irq:
    push ax
    in al, 60h
    cmp al, 0E0h
    jne .k_not_e0
    jmp .eoi
.k_not_e0:

    mov ah, al
    and al, 7Fh

    cmp al, 4Bh                 ; Left Arrow
    jne .chk_right
    test ah, 80h
    jnz .left_rel
    mov byte [cs:key_left], 1
    jmp .eoi
.left_rel:
    mov byte [cs:key_left], 0
    jmp .eoi

.chk_right:
    cmp al, 4Dh                 ; Right Arrow
    jne .chk_space
    test ah, 80h
    jnz .right_rel
    mov byte [cs:key_right], 1
    jmp .eoi
.right_rel:
    mov byte [cs:key_right], 0
    jmp .eoi

.chk_space:
    cmp al, 39h                 ; Space
    jne .chk_shift
    test ah, 80h
    jnz .space_rel
    cmp byte [cs:key_space], 1
    jne .k_space_new
    jmp .eoi
.k_space_new:
    mov byte [cs:key_space], 1
    mov byte [cs:edge_space], 1
    jmp .eoi
.space_rel:
    mov byte [cs:key_space], 0
    mov byte [cs:edge_space_release], 1
    jmp .eoi

.chk_shift:
    cmp al, 2Ah                 ; Left Shift
    jne .chk_up
    test ah, 80h
    jnz .shift_rel
    mov byte [cs:key_shift], 1
    jmp .eoi
.shift_rel:
    mov byte [cs:key_shift], 0
    jmp .eoi

.chk_up:
    cmp al, 48h                 ; Up Arrow
    jne .chk_down
    test ah, 80h
    jnz .up_rel
    cmp byte [cs:key_up], 1
    jne .k_up_new
    jmp .eoi
.k_up_new:
    mov byte [cs:key_up], 1
    mov byte [cs:edge_up], 1
    jmp .eoi
.up_rel:
    mov byte [cs:key_up], 0
    jmp .eoi

.chk_down:
    cmp al, 50h                 ; Down Arrow
    jne .chk_p
    test ah, 80h
    jnz .down_rel
    cmp byte [cs:key_down], 1
    jne .k_down_new
    jmp .eoi
.k_down_new:
    mov byte [cs:key_down], 1
    mov byte [cs:edge_down], 1
    jmp .eoi
.down_rel:
    mov byte [cs:key_down], 0
    jmp .eoi

.chk_p:
    cmp al, 19h                 ; P
    jne .chk_enter
    test ah, 80h
    jnz .p_rel
    cmp byte [cs:key_p], 1
    je .eoi
    mov byte [cs:key_p], 1
    mov byte [cs:edge_p], 1
    jmp .eoi
.p_rel:
    mov byte [cs:key_p], 0
    jmp .eoi

.chk_enter:
    cmp al, 1Ch                 ; Enter
    jne .chk_esc
    test ah, 80h
    jnz .enter_rel
    cmp byte [cs:key_enter], 1
    je .eoi
    mov byte [cs:key_enter], 1
    mov byte [cs:edge_enter], 1
    jmp .eoi
.enter_rel:
    mov byte [cs:key_enter], 0
    jmp .eoi

.chk_esc:
    cmp al, 01h                 ; Esc
    jne .eoi
    test ah, 80h
    jnz .esc_rel
    cmp byte [cs:key_esc], 1
    je .eoi
    mov byte [cs:key_esc], 1
    mov byte [cs:edge_esc], 1
    jmp .eoi
.esc_rel:
    mov byte [cs:key_esc], 0

.eoi:
    mov al, 20h
    out 20h, al
    pop ax
    iret

; Name: clear_edge_keys
; Purpose: Clear pending key press events.
; Inputs: None.
; Outputs: Resets the edge flags in game data.
; Registers changed: None.
clear_edge_keys:
    mov byte [edge_space], 0
    mov byte [edge_space_release], 0
    mov byte [edge_up], 0
    mov byte [edge_down], 0
    mov byte [edge_p], 0
    mov byte [edge_enter], 0
    mov byte [edge_esc], 0
    ret
