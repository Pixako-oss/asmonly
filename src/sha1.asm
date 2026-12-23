%include "asmonly.inc"

section .rodata

align 8, db 0
initial_state: dd 0x67452301, 0xefcdab89, 0x98badcfe, 0x10325476, 0xc3d2e1f0

section .text

method Sha1.hash
    push rbx
    sub rsp, 32
    mov rbx, rdx
    movups xmm0, [initial_state]
    movups [rsp], xmm0
    mov eax, [initial_state + 16]
    mov [rsp + 16], eax
    mov rdx, rsp
    lea rcx, [Sha1.compress]
    call Digest.run
    xor ecx, ecx
.word:
    mov eax, [rsp + rcx * 4]
    bswap eax
    mov [rbx + rcx * 4], eax
    inc ecx
    cmp ecx, 5
    jb .word
    add rsp, 32
    pop rbx
    ret

method Sha1.expand
    xor ecx, ecx
.load:
    mov eax, [rsi + rcx * 4]
    bswap eax
    mov [rdx + rcx * 4], eax
    inc ecx
    cmp ecx, 16
    jb .load
.extend:
    mov eax, [rdx + rcx * 4 - 12]
    xor eax, [rdx + rcx * 4 - 32]
    xor eax, [rdx + rcx * 4 - 56]
    xor eax, [rdx + rcx * 4 - 64]
    rol eax, 1
    mov [rdx + rcx * 4], eax
    inc ecx
    cmp ecx, 80
    jb .extend
    ret

method Sha1.compress
    push r12
    sub rsp, 320
    mov rdx, rsp
    call Sha1.expand
    mov r8d, [rdi]
    mov r9d, [rdi + 4]
    mov r10d, [rdi + 8]
    mov r11d, [rdi + 12]
    mov r12d, [rdi + 16]
    xor ecx, ecx
.round:
    mov eax, r9d
    cmp ecx, 20
    jb .choose
    cmp ecx, 40
    jb .parity_low
    cmp ecx, 60
    jb .majority
    mov esi, 0xca62c1d6
    jmp .parity
.parity_low:
    mov esi, 0x6ed9eba1
.parity:
    xor eax, r10d
    xor eax, r11d
    jmp .mix
.choose:
    mov esi, 0x5a827999
    mov eax, r10d
    xor eax, r11d
    and eax, r9d
    xor eax, r11d
    jmp .mix
.majority:
    mov esi, 0x8f1bbcdc
    or eax, r10d
    and eax, r11d
    mov edx, r9d
    and edx, r10d
    or eax, edx
.mix:
    add eax, esi
    add eax, r12d
    add eax, [rsp + rcx * 4]
    mov edx, r8d
    rol edx, 5
    add eax, edx
    mov r12d, r11d
    mov r11d, r10d
    mov r10d, r9d
    rol r10d, 30
    mov r9d, r8d
    mov r8d, eax
    inc ecx
    cmp ecx, 80
    jb .round
    add [rdi], r8d
    add [rdi + 4], r9d
    add [rdi + 8], r10d
    add [rdi + 12], r11d
    add [rdi + 16], r12d
    add rsp, 320
    pop r12
    ret
