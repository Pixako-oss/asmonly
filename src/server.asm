%include "asmonly.inc"

buffer banner, 128

section .rodata

align 8, db 0
default_signal: dq SIG_DFL, 0, 0, 0

section .text

method Server.allow_waiting
    mov edi, SIGCHLD
    lea rsi, [default_signal]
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

method Server.accept
    sub rsp, SocketAddress_size + 8
    mov qword [rsp + SocketAddress_size], SocketAddress_size
    mov rsi, rsp
    lea rdx, [rsp + SocketAddress_size]
    mov r10d, SOCK_CLOEXEC
    system accept4
    mov edx, [rsp + SocketAddress.address]
    add rsp, SocketAddress_size + 8
    ret

method Server.accept_loop
    push rbx
    push r12
    push r13
    push r14
    mov rbx, rdi
    mov r12, rsi
.accept:
    call Visitors.collect
    mov rdi, r12
    call Server.accept
    test rax, rax
    js .accept
    mov r13, rax
    mov r14d, edx
    call Visitors.collect
    mov rdi, r14
    call Visitors.is_allowed
    test eax, eax
    jz .close
    system fork
    test rax, rax
    js .close
    jz .child
    mov rdi, rax
    mov rsi, r14
    call Visitors.add
.close:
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
    call Server.allow_waiting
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
