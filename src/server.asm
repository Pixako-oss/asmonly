%include "asmonly.inc"

buffer banner, 128

section .rodata

align 8, db 0
ignore_signal: dq SIG_IGN, 0, 0, 0

section .text

method Server.reap_children
    mov edi, SIGCHLD
    lea rsi, [ignore_signal]
    xor edx, edx
    mov r10d, 8
    system rt_sigaction
    ret

method Server.announce
    push rbx
    mov rbx, rdi
    lea rdi, [banner]
    literal rsi, "asmonly is listening on http://localhost:"
    call Buffer.append_string
    lea rdi, [banner]
    mov rsi, [rbx + Server.port]
    call Buffer.append_number
    lea rdi, [banner]
    literal rsi, 10
    call Buffer.append_string
    lea rdi, [banner]
    call Console.print
    pop rbx
    ret

method Server.accept_loop
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov r12, rsi
.accept:
    mov rdi, r12
    xor esi, esi
    xor edx, edx
    system accept
    test rax, rax
    js .accept
    mov r13, rax
    system fork
    test rax, rax
    jz .child
    mov rdi, r13
    system close
    jmp .accept
.child:
    mov rdi, r12
    system close
    mov rdi, [rbx + Server.router]
    mov rsi, r13
    call Connection.serve
    xor edi, edi
    system exit

method Server.run
    push rbx
    push r12
    mov rbx, rdi
    mov rdi, [rbx + Server.address]
    mov rsi, [rbx + Server.port]
    call Socket.listen
    test rax, rax
    js .failed
    mov r12, rax
    call Server.reap_children
    mov rdi, rbx
    call Server.announce
    mov rdi, rbx
    mov rsi, r12
    call Server.accept_loop
.failed:
    print "asmonly could not open the port, it may already be in use", 10
    mov eax, 1
    pop r12
    pop rbx
    ret
