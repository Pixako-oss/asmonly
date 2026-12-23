%include "asmonly.inc"

%define DER_SEQUENCE 0x30
%define DER_INTEGER 0x02
%define DER_BIT_STRING 0x03

buffer der, 1024

section .text

method Der.read
    xor eax, eax
    lea rcx, [rdi + 2]
    cmp rcx, rsi
    ja .done
    cmp [rdi], dl
    jne .done
    movzx r8d, byte [rdi + 1]
    cmp r8d, 0x80
    jb .check
    and r8d, 0x7f
    cmp r8d, 2
    ja .done
    mov r9d, r8d
    xor r8d, r8d
.length:
    cmp rcx, rsi
    jae .done
    shl r8d, 8
    movzx r10d, byte [rcx]
    or r8d, r10d
    inc rcx
    dec r9d
    jnz .length
.check:
    lea r9, [rcx + r8]
    cmp r9, rsi
    ja .done
    mov rax, rcx
    mov rdx, r8
.done:
    ret

%macro expect 1
    mov dl, %1
    call Der.read
    test rax, rax
    jz .invalid
%endmacro

method RsaKey.parse_der
    push rbx
    push r12
    mov rbx, rdi
    mov rdi, rsi
    mov rsi, rdx
    expect DER_SEQUENCE
    mov rdi, rax
    expect DER_SEQUENCE
    lea rdi, [rax + rdx]
    expect DER_BIT_STRING
    lea rdi, [rax + 1]
    expect DER_SEQUENCE
    mov rdi, rax
    expect DER_INTEGER
    lea r12, [rax + rdx]
    test rdx, rdx
    jz .invalid
    cmp byte [rax], 0
    jne .modulus
    inc rax
    dec rdx
.modulus:
    mov [rbx + RsaKey.modulus], rax
    mov [rbx + RsaKey.length], rdx
    mov rdi, r12
    expect DER_INTEGER
    cmp rdx, 7
    ja .invalid
    xor ecx, ecx
.exponent:
    test rdx, rdx
    jz .valid
    shl rcx, 8
    movzx r8d, byte [rax]
    or rcx, r8
    inc rax
    dec rdx
    jmp .exponent
.valid:
    mov [rbx + RsaKey.exponent], rcx
    mov eax, 1
    jmp .done
.invalid:
    xor eax, eax
.done:
    pop r12
    pop rbx
    ret

method RsaKey.parse
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov r12, [rsi + String.data]
    mov r13, [rsi + String.length]
    lea rdi, [der]
    call Buffer.clear
    mov rdi, r12
    mov rsi, r13
    mov dl, 10
    call String.index
    add r12, rax
    sub r13, rax
    mov rdi, r12
    mov rsi, r13
    mov dl, "-"
    call String.index
    lea rdi, [der]
    mov rsi, r12
    mov rdx, rax
    call Base64.decode
    mov rdi, rbx
    mov rsi, [der + String.data]
    mov rdx, rsi
    add rdx, [der + String.length]
    call RsaKey.parse_der
    pop r13
    pop r12
    pop rbx
    ret
