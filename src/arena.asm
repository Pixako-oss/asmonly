%include "asmonly.inc"

buffer arena, 262144

section .text

method Arena.store
    push rbx
    mov rbx, [arena + String.data]
    add rbx, [arena + String.length]
    mov rdx, rsi
    mov rsi, rdi
    lea rdi, [arena]
    call Buffer.append
    xor eax, eax
    cmp qword [arena + Buffer.overflow], 0
    cmove rax, rbx
    pop rbx
    ret
