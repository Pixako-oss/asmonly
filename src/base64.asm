%include "asmonly.inc"

section .text

method Base64.digit
    movzx eax, byte [rdi]
    cmp al, "+"
    je .plus
    cmp al, "/"
    je .slash
    sub eax, "0"
    cmp eax, 10
    jb .number
    sub eax, "A" - "0"
    cmp eax, 26
    jb .done
    sub eax, "a" - "A"
    cmp eax, 26
    jb .lower
    mov eax, -1
    ret
.plus:
    mov eax, 62
    ret
.slash:
    mov eax, 63
    ret
.number:
    add eax, 52
    ret
.lower:
    add eax, 26
.done:
    ret

method Base64.decode
    push rbx
    push rbp
    push r12
    push r13
    push r14
    sub rsp, 16
    mov rbx, rdi
    mov r12, rsi
    lea r13, [rsi + rdx]
    xor ebp, ebp
    xor r14d, r14d
.next:
    cmp r12, r13
    jae .done
    mov rdi, r12
    inc r12
    call Base64.digit
    test eax, eax
    js .next
    shl ebp, 6
    or ebp, eax
    add r14d, 6
    cmp r14d, 8
    jb .next
    sub r14d, 8
    mov ecx, r14d
    mov eax, ebp
    shr eax, cl
    mov [rsp], al
    mov rdi, rbx
    mov rsi, rsp
    mov edx, 1
    call Buffer.append
    jmp .next
.done:
    add rsp, 16
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
