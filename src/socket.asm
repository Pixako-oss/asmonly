%include "asmonly.inc"

section .rodata

align 8, db 0
network_timeout: dq 5, 0

align 8, db 0
enabled: dq 1

section .text

method Socket.send_at_once
    mov esi, IPPROTO_TCP
    mov edx, TCP_NODELAY
    lea r10, [enabled]
    mov r8d, 4
    system setsockopt
    ret

method Socket.hold
    mov r10d, MSG_MORE
    xor r8d, r8d
    xor r9d, r9d
    system sendto
    ret

method Socket.limit
    push rbx
    mov rbx, rdi
    mov esi, SOL_SOCKET
    mov edx, SO_SNDTIMEO
    lea r10, [network_timeout]
    mov r8d, 16
    system setsockopt
    mov rdi, rbx
    mov esi, SOL_SOCKET
    mov edx, SO_RCVTIMEO
    lea r10, [network_timeout]
    mov r8d, 16
    system setsockopt
    pop rbx
    ret

method Socket.listen
    push rbx
    push r12
    push r13
    sub rsp, SocketAddress_size
    mov r12, rdi
    mov r13, rsi
    mov edi, AF_INET
    mov esi, SOCK_STREAM | SOCK_CLOEXEC
    xor edx, edx
    system socket
    test rax, rax
    js .done
    mov rbx, rax
    mov dword [rsp], 1
    mov rdi, rbx
    mov esi, SOL_SOCKET
    mov edx, SO_REUSEADDR
    mov r10, rsp
    mov r8d, 4
    system setsockopt
    mov rdi, rbx
    call Socket.send_at_once
    mov word [rsp + SocketAddress.family], AF_INET
    mov eax, r13d
    xchg al, ah
    mov [rsp + SocketAddress.port], ax
    mov [rsp + SocketAddress.address], r12d
    mov qword [rsp + SocketAddress.padding], 0
    mov rdi, rbx
    mov rsi, rsp
    mov edx, SocketAddress_size
    system bind
    test rax, rax
    js .done
    mov rdi, rbx
    mov esi, BACKLOG
    system listen
    test rax, rax
    js .done
    mov rax, rbx
.done:
    add rsp, SocketAddress_size
    pop r13
    pop r12
    pop rbx
    ret

method Socket.write_all
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx
.write:
    test r13, r13
    jz .done
    mov rdi, rbx
    mov rsi, r12
    mov rdx, r13
    system write
    test rax, rax
    jle .done
    add r12, rax
    sub r13, rax
    jmp .write
.done:
    pop r13
    pop r12
    pop rbx
    ret

method Socket.finish
    push rbx
    sub rsp, 512
    mov rbx, rdi
    mov esi, SHUT_WR
    system shutdown
.drain:
    mov rdi, rbx
    mov rsi, rsp
    mov edx, 512
    system read
    test rax, rax
    jg .drain
    mov rdi, rbx
    system close
    add rsp, 512
    pop rbx
    ret

method Socket.connect
    push rbx
    push r12
    push r13
    sub rsp, SocketAddress_size
    mov r12d, edi
    mov r13d, esi
    mov esi, edx
    or esi, SOCK_CLOEXEC
    mov edi, AF_INET
    xor edx, edx
    system socket
    test rax, rax
    js .done
    mov rbx, rax
    mov rdi, rbx
    call Socket.limit
    mov rdi, rbx
    call Socket.send_at_once
    mov word [rsp + SocketAddress.family], AF_INET
    mov eax, r13d
    xchg al, ah
    mov [rsp + SocketAddress.port], ax
    mov [rsp + SocketAddress.address], r12d
    mov qword [rsp + SocketAddress.padding], 0
    mov rdi, rbx
    mov rsi, rsp
    mov edx, SocketAddress_size
    system connect
    test rax, rax
    js .failed
    mov rax, rbx
    jmp .done
.failed:
    mov rdi, rbx
    system close
    mov rax, -1
.done:
    add rsp, SocketAddress_size
    pop r13
    pop r12
    pop rbx
    ret

method Socket.read_all
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx
.read:
    test r13, r13
    jz .complete
    mov rdi, rbx
    mov rsi, r12
    mov rdx, r13
    system read
    test rax, rax
    jle .failed
    add r12, rax
    sub r13, rax
    jmp .read
.complete:
    mov eax, 1
    jmp .done
.failed:
    xor eax, eax
.done:
    pop r13
    pop r12
    pop rbx
    ret
