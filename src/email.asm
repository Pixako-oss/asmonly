%include "asmonly.inc"

%define EMAIL_MAXIMUM 254

section .text

method Email.is_valid
    mov rsi, [rdi + String.length]
    mov rdi, [rdi + String.data]
    cmp rsi, EMAIL_MAXIMUM
    ja .invalid
    xor ecx, ecx
    xor r8d, r8d
    xor r9d, r9d
    mov dl, "."
.next:
    cmp rcx, rsi
    jae .finish
    mov al, [rdi + rcx]
    inc rcx
    cmp al, " "
    jbe .invalid
    cmp al, "?"
    je .invalid
    cmp al, 127
    je .invalid
    cmp al, "@"
    je .at
    cmp al, "."
    jne .advance
    cmp dl, "."
    je .invalid
    mov r9, r8
    jmp .advance
.at:
    test r8d, r8d
    jnz .invalid
    cmp dl, "."
    je .invalid
    inc r8d
    mov al, "."
.advance:
    mov dl, al
    jmp .next
.finish:
    cmp dl, "."
    je .invalid
    mov eax, r9d
    ret
.invalid:
    xor eax, eax
    ret
