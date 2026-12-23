%include "asmonly.inc"

struc SocketAddress
    .family resw 1
    .port resw 1
    .address resd 1
    .padding resq 1
endstruc

section .text

method Socket.listen
    push rbx
    push r12
    push r13
    sub rsp, SocketAddress_size
    mov r12, rdi
    mov r13, rsi
    mov edi, AF_INET
    mov esi, SOCK_STREAM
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
