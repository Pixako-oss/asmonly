%include "asmonly.inc"

section .text

method Parameter.matches
    cmp rdx, [rsi + String.length]
    jne .different
    mov rsi, [rsi + String.data]
    jmp Memory.equals
.different:
    xor eax, eax
    ret

method Request.parameter
    add rdi, Request.query

method Parameter.find
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    mov rbx, [rdi + String.data]
    mov r12, [rdi + String.length]
    mov r13, rsi
    mov r14, rdx
.next:
    test r12, r12
    jz .missing
    mov rdi, rbx
    mov rsi, r12
    mov dl, "&"
    call String.index
    mov r15, rax
    mov rdi, rbx
    mov rsi, r15
    mov dl, "="
    call String.index
    mov rbp, rax
    mov rdi, rbx
    mov rsi, r13
    mov rdx, rbp
    call Parameter.matches
    test eax, eax
    jnz .found
    add rbx, r15
    sub r12, r15
    jz .missing
    inc rbx
    dec r12
    jmp .next
.found:
    sub r15, rbp
    jz .present
    mov rdi, r14
    lea rsi, [rbx + rbp + 1]
    lea rdx, [r15 - 1]
    call Url.decode
.present:
    mov eax, 1
    jmp .done
.missing:
    xor eax, eax
.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
