%include "asmonly.inc"

%define MAXIMUM_LENGTH 512
%define OVERHEAD SHA1_SIZE * 2 + 2

section .bss

mask_input: resb MAXIMUM_LENGTH + 4

section .text

method Memory.xor
.next:
    test rdx, rdx
    jz .done
    mov al, [rsi]
    xor [rdi], al
    inc rdi
    inc rsi
    dec rdx
    jmp .next
.done:
    ret

method Oaep.apply_mask
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 24
    mov rbx, rdi
    mov r12, rsi
    mov r13, rcx
    xor r14d, r14d
    lea rdi, [mask_input]
    mov rsi, rdx
    rep movsb
.block:
    mov eax, r14d
    bswap eax
    lea rdi, [mask_input]
    mov [rdi + r13], eax
    lea rsi, [r13 + 4]
    mov rdx, rsp
    call Sha1.hash
    mov edx, SHA1_SIZE
    cmp r12, rdx
    cmovb rdx, r12
    sub r12, rdx
    mov rdi, rbx
    mov rsi, rsp
    add rbx, rdx
    call Memory.xor
    inc r14d
    test r12, r12
    jnz .block
    add rsp, 24
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

method Oaep.pad
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx
    xor eax, eax
    cmp r12, MAXIMUM_LENGTH
    ja .done
    mov rcx, [r13 + String.length]
    lea rdx, [rcx + OVERHEAD]
    cmp rdx, r12
    ja .done
    mov rcx, r12
    rep stosb
    mov rcx, [r13 + String.length]
    lea rdi, [rbx + r12]
    sub rdi, rcx
    mov byte [rdi - 1], 1
    mov rsi, [r13 + String.data]
    rep movsb
    mov rdi, rbx
    xor esi, esi
    lea rdx, [rbx + 1 + SHA1_SIZE]
    call Sha1.hash
    lea rdi, [rbx + 1]
    mov esi, SHA1_SIZE
    call Random.fill
    lea rdi, [rbx + 1 + SHA1_SIZE]
    lea rsi, [r12 - 1 - SHA1_SIZE]
    lea rdx, [rbx + 1]
    mov ecx, SHA1_SIZE
    call Oaep.apply_mask
    lea rdi, [rbx + 1]
    mov esi, SHA1_SIZE
    lea rdx, [rbx + 1 + SHA1_SIZE]
    lea rcx, [r12 - 1 - SHA1_SIZE]
    call Oaep.apply_mask
    mov eax, 1
.done:
    pop r13
    pop r12
    pop rbx
    ret
