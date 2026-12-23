%include "asmonly.inc"

section .text

method Digest.run
    push rbx
    push rbp
    push r12
    push r13
    push r14
    sub rsp, 128
    mov rbx, rdi
    mov r12, rsi
    mov rbp, rsi
    mov r13, rdx
    mov r14, rcx
.block:
    cmp r12, 64
    jb .final
    mov rdi, r13
    mov rsi, rbx
    call r14
    add rbx, 64
    sub r12, 64
    jmp .block
.final:
    mov rdi, rsp
    mov ecx, 16
    xor eax, eax
    rep stosq
    mov rdi, rsp
    mov rsi, rbx
    mov rcx, r12
    rep movsb
    mov byte [rsp + r12], 0x80
    shl rbp, 3
    bswap rbp
    cmp r12, 56
    jae .long
    mov [rsp + 56], rbp
    jmp .last
.long:
    mov [rsp + 120], rbp
    mov rdi, r13
    mov rsi, rsp
    call r14
    lea rsi, [rsp + 64]
    mov rdi, r13
    call r14
    jmp .done
.last:
    mov rdi, r13
    mov rsi, rsp
    call r14
.done:
    add rsp, 128
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
