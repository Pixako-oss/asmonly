%include "asmonly.inc"

section .text

method Random.fill
    push rbx
    push r12
    mov rbx, rdi
    mov r12, rsi
.next:
    mov rdi, rbx
    mov rsi, r12
    xor edx, edx
    system getrandom
    test rax, rax
    jle .failed
    add rbx, rax
    sub r12, rax
    jnz .next
    pop r12
    pop rbx
    ret
.failed:
    mov edi, 1
    system exit
