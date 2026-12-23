%include "asmonly.inc"
%include "montgomery.inc"

section .text

method Montgomery.reduce
    mov rcx, [rdi + Montgomery.limbs]
    test rdx, rdx
    jnz .subtract
    lea r8, [rcx - 1]
.compare:
    mov rax, [rsi + r8 * 8]
    cmp rax, [rdi + Montgomery.modulus + r8 * 8]
    ja .subtract
    jb .done
    dec r8
    jns .compare
.subtract:
    xor r8d, r8d
    xor r9d, r9d
.limb:
    mov rax, [rsi + r8 * 8]
    neg r9
    sbb rax, [rdi + Montgomery.modulus + r8 * 8]
    sbb r9, r9
    neg r9
    mov [rsi + r8 * 8], rax
    inc r8
    cmp r8, rcx
    jb .limb
.done:
    ret

method Montgomery.double
    mov rcx, [rdi + Montgomery.limbs]
    xor r8d, r8d
    xor edx, edx
.limb:
    mov rax, [rsi + r8 * 8]
    mov r9, rax
    shr r9, 63
    lea rax, [rax * 2]
    or rax, rdx
    mov [rsi + r8 * 8], rax
    mov rdx, r9
    inc r8
    cmp r8, rcx
    jb .limb
    jmp Montgomery.reduce

method Montgomery.prepare
    push rbx
    push r12
    mov rbx, rdi
    mov rcx, [rbx + Montgomery.modulus]
    mov rax, rcx
    mov edx, 5
.newton:
    mov r8, rcx
    imul r8, rax
    neg r8
    add r8, 2
    imul rax, r8
    dec edx
    jnz .newton
    neg rax
    mov [rbx + Montgomery.inverse], rax
    lea rdi, [rbx + Montgomery.square]
    mov ecx, LIMB_CAPACITY
    xor eax, eax
    rep stosq
    mov qword [rbx + Montgomery.square], 1
    mov r12, [rbx + Montgomery.limbs]
    shl r12, 7
.double:
    mov rdi, rbx
    lea rsi, [rbx + Montgomery.square]
    call Montgomery.double
    dec r12
    jnz .double
    pop r12
    pop rbx
    ret

method Montgomery.accumulate
    xor r8d, r8d
    xor r9d, r9d
.limb:
    mov rax, [rsi + r8 * 8]
    mul r10
    add rax, r9
    adc rdx, 0
    add [r11 + r8 * 8], rax
    adc rdx, 0
    mov r9, rdx
    inc r8
    cmp r8, rcx
    jb .limb
    add [r11 + rcx * 8], r9
    adc qword [r11 + rcx * 8 + 8], 0
    ret

method Montgomery.multiply
    push rbx
    push rbp
    push r12
    push r13
    push r14
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx
    mov r14, rcx
    lea rdi, [rbx + Montgomery.product]
    mov ecx, LIMB_CAPACITY * 2 + 2
    xor eax, eax
    rep stosq
    mov rcx, [rbx + Montgomery.limbs]
    lea r11, [rbx + Montgomery.product]
    xor ebp, ebp
.limb:
    mov rsi, r13
    mov r10, [r14 + rbp * 8]
    call Montgomery.accumulate
    mov r10, [r11]
    imul r10, [rbx + Montgomery.inverse]
    lea rsi, [rbx + Montgomery.modulus]
    call Montgomery.accumulate
    add r11, 8
    inc rbp
    cmp rbp, rcx
    jb .limb
    mov rdi, rbx
    mov rsi, r11
    mov rdx, [r11 + rcx * 8]
    call Montgomery.reduce
    mov rdi, r12
    mov rsi, r11
    mov rcx, [rbx + Montgomery.limbs]
    rep movsq
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
