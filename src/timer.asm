; =========================================================================
; timer.asm - PIT timer (24 Hz) install/restore, timer IRQ, frame sync
; Included from main.asm. No code outside procedures, no ORG in this file.
; =========================================================================
; TEAM OWNERSHIP (Project Guide): Hassan - Module 8 (timer interrupt and frame timing).

; Name: install_timer
; Purpose: Configure the PIT for game ticks and install IRQ0 handling.
; Inputs: DS = program data segment.
; Outputs: Stores the old INT 08h vector and sets timer_installed.
; Registers changed: AX, BX, DX.
install_timer:
    push ds
    push es
    mov ax, 3508h
    int 21h
    mov [old_int08_off], bx
    mov [old_int08_seg], es

    cli
    mov al, 36h
    out 43h, al
    mov ax, PIT_DIVISOR
    out 40h, al
    mov al, ah
    out 40h, al

    push cs
    pop ds
    mov dx, timer_irq
    mov ax, 2508h
    int 21h
    mov byte [timer_installed], 1
    sti
    pop es
    pop ds
    ret

; Name: restore_timer
; Purpose: Restore the default PIT rate and the prior IRQ0 handler.
; Inputs: Saved INT 08h vector and timer_installed.
; Outputs: Restores the vector and clears timer_installed.
; Registers changed: AX, DX.
restore_timer:
    cmp byte [timer_installed], 0
    je .done
    push ds
    cli
    mov al, 36h
    out 43h, al
    xor al, al
    out 40h, al
    out 40h, al

    mov dx, [old_int08_off]
    mov ax, [old_int08_seg]
    mov ds, ax
    mov ax, 2508h
    int 21h
    sti
    pop ds
    mov byte [timer_installed], 0
.done:
    ret

; Name: timer_irq
; Purpose: Count a hardware tick and call the BIOS timer at its normal rate.
; Inputs: IRQ0 and saved INT 08h vector.
; Outputs: Updates tick counters and acknowledges or chains the interrupt.
; Registers changed: None (preserved before chaining).
timer_irq:
    push ax
    inc word [cs:pit_ticks]
    add word [cs:pit_acc], PIT_DIVISOR
    jc .chain_bios
    mov al, 20h
    out 20h, al
    pop ax
    iret
.chain_bios:
    pop ax
    jmp far [cs:old_int08_off]

; Name: wait_frame_tick
; Purpose: Wait for the next hardware tick before advancing a frame.
; Inputs: pit_ticks and enabled interrupts.
; Outputs: Increments global_frame.
; Registers changed: AX.
wait_frame_tick:
    mov ax, [pit_ticks]
.spin:
    hlt
    cmp ax, [pit_ticks]
    je .spin
    inc word [global_frame]
    ret
