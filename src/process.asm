%include "asmonly.inc"

section .rodata

align 8, db 0
default_signal: dq SIG_DFL, 0, 0, 0

section .text

method Process.start
    push rbx
    mov rbx, rdi
    mov edi, esi
    mov r12d, edx
    mov esi, STDIN
    system dup2
    mov edi, r12d
    mov esi, STDOUT
    system dup2
    mov rdi, [rbx]
    mov rsi, rbx
    mov rdx, [Env.block]
    system execve
    mov edi, 127
    system exit

method Process.collect
    push rbx
    push r12
    mov rbx, rdi
    mov r12, rsi
.next:
    mov rdx, [r12 + Buffer.capacity]
    sub rdx, [r12 + String.length]
    jz .done
    mov rsi, [r12 + String.data]
    add rsi, [r12 + String.length]
    mov rdi, rbx
    system read
    test rax, rax
    jle .done
    add [r12 + String.length], rax
    jmp .next
.done:
    pop r12
    pop rbx
    ret

method Process.run
    push rbx
    push rbp
    push r12
    push r13
    push r14
    sub rsp, 32
    mov r12, rdi
    mov r13, rsi
    mov r14, rdx
    mov ebp, 127 << 8
    mov edi, SIGCHLD
    lea rsi, [default_signal]
    xor edx, edx
    mov r10d, 8
    system rt_sigaction
    mov rdi, rsp
    mov esi, O_CLOEXEC
    system pipe2
    test rax, rax
    js .done
    lea rdi, [rsp + 8]
    mov esi, O_CLOEXEC
    system pipe2
    test rax, rax
    js .done
    system fork
    test rax, rax
    js .done
    jnz .parent
    mov rdi, r12
    mov esi, [rsp]
    mov edx, [rsp + 12]
    call Process.start
.parent:
    mov rbx, rax
    mov edi, [rsp]
    system close
    mov edi, [rsp + 12]
    system close
    mov edi, [rsp + 4]
    mov rsi, [r13 + String.data]
    mov rdx, [r13 + String.length]
    call Socket.write_all
    mov edi, [rsp + 4]
    system close
    mov edi, [rsp + 8]
    mov rsi, r14
    call Process.collect
    mov edi, [rsp + 8]
    system close
    mov rdi, rbx
    lea rsi, [rsp + 16]
    xor edx, edx
    xor r10d, r10d
    system wait4
    mov ebp, [rsp + 16]
.done:
    mov eax, ebp
    add rsp, 32
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
