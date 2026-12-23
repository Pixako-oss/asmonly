%include "asmonly.inc"

section .rodata

digits: db "0123456789abcdef"

section .text

method Hex.encode
    push rbx
    push r12
    push r13
    sub rsp, 16
    mov rbx, rdi
    mov r12, rsi
    lea r13, [rsi + rdx]
.next:
    cmp r12, r13
    jae .done
    movzx eax, byte [r12]
    inc r12
    mov ecx, eax
    shr eax, 4
    and ecx, 15
    lea rdx, [digits]
    mov al, [rdx + rax]
    mov ah, [rdx + rcx]
    mov [rsp], ax
    mov rdi, rbx
    mov rsi, rsp
    mov edx, 2
    call Buffer.append
    jmp .next
.done:
    add rsp, 16
    pop r13
    pop r12
    pop rbx
    ret
