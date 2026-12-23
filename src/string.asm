%include "asmonly.inc"

section .text

method Memory.equals
    mov rcx, rdx
    xor eax, eax
    repe cmpsb
    sete al
    ret

method String.equals
    mov rdx, [rdi + String.length]
    cmp rdx, [rsi + String.length]
    jne .different
    mov rdi, [rdi + String.data]
    mov rsi, [rsi + String.data]
    jmp Memory.equals
.different:
    xor eax, eax
    ret

method String.index
    xor eax, eax
.scan:
    cmp rax, rsi
    jae .done
    cmp [rdi + rax], dl
    je .done
    inc rax
    jmp .scan
.done:
    ret
