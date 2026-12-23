%include "asmonly.inc"

section .rodata

align 8, db 0
initial_state: dd 0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19
round_constants:
    dd 0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5
    dd 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174
    dd 0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da
    dd 0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967
    dd 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85
    dd 0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070
    dd 0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3
    dd 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2

section .text

method Sha256.hash
    push rbx
    sub rsp, 32
    mov rbx, rdx
    movups xmm0, [initial_state]
    movups [rsp], xmm0
    movups xmm0, [initial_state + 16]
    movups [rsp + 16], xmm0
    mov rdx, rsp
    lea rcx, [Sha256.compress]
    call Digest.run
    xor ecx, ecx
.word:
    mov eax, [rsp + rcx * 4]
    bswap eax
    mov [rbx + rcx * 4], eax
    inc ecx
    cmp ecx, 8
    jb .word
    add rsp, 32
    pop rbx
    ret

%macro sigma 5
    mov %1, %2
    ror %1, %3
    mov ebp, %2
    ror ebp, %4
    xor %1, ebp
    mov ebp, %2
    %5
    xor %1, ebp
%endmacro

method Sha256.expand
    push rbx
    push rbp
    xor ecx, ecx
.load:
    mov eax, [rsi + rcx * 4]
    bswap eax
    mov [rdx + rcx * 4], eax
    inc ecx
    cmp ecx, 16
    jb .load
.extend:
    mov ebx, [rdx + rcx * 4 - 60]
    sigma eax, ebx, 7, 18, {shr ebp, 3}
    add eax, [rdx + rcx * 4 - 64]
    add eax, [rdx + rcx * 4 - 28]
    mov ebx, [rdx + rcx * 4 - 8]
    sigma esi, ebx, 17, 19, {shr ebp, 10}
    add eax, esi
    mov [rdx + rcx * 4], eax
    inc ecx
    cmp ecx, 64
    jb .extend
    pop rbp
    pop rbx
    ret

method Sha256.compress
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 256
    mov rdx, rsp
    call Sha256.expand
    mov r8d, [rdi]
    mov r9d, [rdi + 4]
    mov r10d, [rdi + 8]
    mov r11d, [rdi + 12]
    mov r12d, [rdi + 16]
    mov r13d, [rdi + 20]
    mov r14d, [rdi + 24]
    mov r15d, [rdi + 28]
    lea rsi, [round_constants]
    xor ecx, ecx
.round:
    sigma eax, r12d, 6, 11, {ror ebp, 25}
    add eax, r15d
    mov ebx, r13d
    xor ebx, r14d
    and ebx, r12d
    xor ebx, r14d
    add eax, ebx
    add eax, [rsi + rcx * 4]
    add eax, [rsp + rcx * 4]
    sigma edx, r8d, 2, 13, {ror ebp, 22}
    mov ebx, r8d
    or ebx, r9d
    and ebx, r10d
    mov ebp, r8d
    and ebp, r9d
    or ebx, ebp
    add edx, ebx
    mov r15d, r14d
    mov r14d, r13d
    mov r13d, r12d
    lea r12d, [r11d + eax]
    mov r11d, r10d
    mov r10d, r9d
    mov r9d, r8d
    lea r8d, [eax + edx]
    inc ecx
    cmp ecx, 64
    jb .round
    add [rdi], r8d
    add [rdi + 4], r9d
    add [rdi + 8], r10d
    add [rdi + 12], r11d
    add [rdi + 16], r12d
    add [rdi + 20], r13d
    add [rdi + 24], r14d
    add [rdi + 28], r15d
    add rsp, 256
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
