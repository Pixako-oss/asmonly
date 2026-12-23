%include "asmonly.inc"
%include "montgomery.inc"

section .bss

context: resb Montgomery_size

%macro assign_limbs 2
    lea rdi, [%1]
    lea rsi, [%2]
    mov ecx, LIMB_CAPACITY
    rep movsq
%endmacro

section .text

method Rsa.reverse
    lea rsi, [rsi + rdx - 1]
.next:
    mov al, [rsi]
    mov [rdi], al
    inc rdi
    dec rsi
    dec rdx
    jnz .next
    ret

method Rsa.is_supported
    xor eax, eax
    mov rcx, [rdi + RsaKey.length]
    test rcx, 7
    jnz .done
    cmp rcx, 128
    jb .done
    cmp rcx, LIMB_CAPACITY * 8
    ja .done
    cmp qword [rdi + RsaKey.exponent], 2
    jbe .done
    mov rdx, [rdi + RsaKey.modulus]
    test byte [rdx + rcx - 1], 1
    setnz al
.done:
    ret

method Rsa.multiply_result
    lea rdi, [context]
    lea rsi, [context + Montgomery.result]
    mov rdx, rsi
    jmp Montgomery.multiply

method Rsa.exponentiate
    push rbx
    push r12
    mov rbx, rdi
    lea rdi, [context]
    lea rsi, [context + Montgomery.base]
    mov rdx, rsi
    lea rcx, [context + Montgomery.square]
    call Montgomery.multiply
    assign_limbs context + Montgomery.result, context + Montgomery.base
    bsr r12, rbx
.bit:
    dec r12
    js .finish
    lea rcx, [context + Montgomery.result]
    call Rsa.multiply_result
    bt rbx, r12
    jnc .bit
    lea rcx, [context + Montgomery.base]
    call Rsa.multiply_result
    jmp .bit
.finish:
    mov qword [context + Montgomery.one], 1
    lea rcx, [context + Montgomery.one]
    call Rsa.multiply_result
    pop r12
    pop rbx
    ret

method Rsa.power
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx
    call Rsa.is_supported
    test eax, eax
    jz .done
    mov rax, [rbx + RsaKey.length]
    shr rax, 3
    mov [context + Montgomery.limbs], rax
    lea rdi, [context + Montgomery.modulus]
    mov rsi, [rbx + RsaKey.modulus]
    mov rdx, [rbx + RsaKey.length]
    call Rsa.reverse
    lea rdi, [context + Montgomery.base]
    mov rsi, r12
    mov rdx, [rbx + RsaKey.length]
    call Rsa.reverse
    lea rdi, [context]
    call Montgomery.prepare
    mov rdi, [rbx + RsaKey.exponent]
    call Rsa.exponentiate
    mov rdi, r13
    lea rsi, [context + Montgomery.result]
    mov rdx, [rbx + RsaKey.length]
    call Rsa.reverse
    mov eax, 1
.done:
    pop r13
    pop r12
    pop rbx
    ret
