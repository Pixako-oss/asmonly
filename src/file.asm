%include "asmonly.inc"

section .text

method File.read
    push rbx
    push r12
    mov rbx, rsi
    mov rdi, [rdi + String.data]
    mov esi, O_CLOEXEC
    xor edx, edx
    system open
    test rax, rax
    js .missing
    mov r12, rax
.next:
    mov rdx, [rbx + Buffer.capacity]
    sub rdx, [rbx + String.length]
    jz .done
    mov rsi, [rbx + String.data]
    add rsi, [rbx + String.length]
    mov rdi, r12
    system read
    test rax, rax
    jle .done
    add [rbx + String.length], rax
    jmp .next
.done:
    mov rdi, r12
    system close
    mov eax, 1
    jmp .exit
.missing:
    xor eax, eax
.exit:
    pop r12
    pop rbx
    ret
