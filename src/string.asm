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

method String.starts_with
    mov rdx, [rsi + String.length]
    cmp rdx, [rdi + String.length]
    ja .no
    mov rdi, [rdi + String.data]
    mov rsi, [rsi + String.data]
    jmp Memory.equals
.no:
    xor eax, eax
    ret

method String.parse_number
    mov rsi, [rdi + String.data]
    mov rdx, [rdi + String.length]
    xor eax, eax
    mov ecx, 18
    cmp rdx, rcx
    ja .invalid
.digit:
    test rdx, rdx
    jz .done
    movzx ecx, byte [rsi]
    sub ecx, "0"
    cmp ecx, 9
    ja .invalid
    imul rax, rax, 10
    add rax, rcx
    inc rsi
    dec rdx
    jmp .digit
.invalid:
    xor eax, eax
.done:
    ret
