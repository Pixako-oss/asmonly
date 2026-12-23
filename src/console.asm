%include "asmonly.inc"

section .text

method Console.print
    mov rdx, [rdi + String.length]
    mov rsi, [rdi + String.data]
    mov edi, STDOUT
    jmp Socket.write_all

method Arguments.port
    mov rax, rsi
    cmp qword [rdi], 2
    jb .done
    mov rsi, [rdi + 16]
    xor eax, eax
.digit:
    movzx ecx, byte [rsi]
    test ecx, ecx
    jz .done
    sub ecx, "0"
    cmp ecx, 9
    ja .invalid
    imul eax, eax, 10
    add eax, ecx
    cmp eax, 65535
    ja .invalid
    inc rsi
    jmp .digit
.invalid:
    xor eax, eax
.done:
    ret
