%include "asmonly.inc"

section .text

method Address.is_private
    bswap edi
    mov eax, 1
    mov ecx, edi
    shr ecx, 24
    cmp ecx, 127
    je .done
    cmp ecx, 10
    je .done
    mov ecx, edi
    shr ecx, 20
    cmp ecx, 0xac1
    je .done
    mov ecx, edi
    shr ecx, 16
    cmp ecx, 0xc0a8
    je .done
    xor eax, eax
.done:
    ret

method Address.parse
    mov rcx, [rdi + String.length]
    mov rdi, [rdi + String.data]
    add rcx, rdi
    xor r8d, r8d
    mov r9d, 4
.octet:
    xor eax, eax
    xor r10d, r10d
.digit:
    cmp rdi, rcx
    jae .finish
    movzx edx, byte [rdi]
    sub edx, "0"
    cmp edx, 9
    ja .finish
    lea eax, [eax + eax * 4]
    lea eax, [eax * 2 + edx]
    cmp eax, 255
    ja .invalid
    inc r10d
    inc rdi
    jmp .digit
.finish:
    test r10d, r10d
    jz .invalid
    shl r8d, 8
    or r8d, eax
    dec r9d
    jz .end
    cmp rdi, rcx
    jae .invalid
    cmp byte [rdi], "."
    jne .invalid
    inc rdi
    jmp .octet
.end:
    cmp rdi, rcx
    jne .invalid
    bswap r8d
    mov [rsi], r8d
    mov eax, 1
    ret
.invalid:
    xor eax, eax
    ret
