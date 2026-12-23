%include "asmonly.inc"

%define BODY_CAPACITY 262144

buffer body, BODY_CAPACITY
buffer extra_headers, 4096

section .data

align 8, db 0
response:
istruc Response
    at Response.status, dq Status.ok
    at Response.type, dq ContentType.plain
    at Response.body, dq body
    at Response.headers, dq extra_headers
    at Response.persistent, dq 0
iend

section .rodata

align 8, db 0
default_signal: dq SIG_DFL, 0, 0, 0

section .bss

request: resb Request_size

section .text

method Connection.limit
    system alarm
    ret

method Connection.reset
    lea rdi, [request]
    xor eax, eax
    mov ecx, Request.data
    rep stosb
    ret

method Connection.allow_waiting
    mov edi, SIGCHLD
    lea rsi, [default_signal]
    xor edx, edx
    mov r10d, 8
    system rt_sigaction
    ret

method Connection.wait
    sub rsp, 24
    mov qword [rsp], 1
    mov rsi, rsp
    xor edx, edx
    xor r10d, r10d
    system wait4
    mov eax, [rsp]
    add rsp, 24
    ret

method Connection.respond
    push rbx
    mov rbx, rsi
    test rdx, rdx
    jnz .fail
    lea rsi, [request]
    lea rdx, [response]
    call Router.dispatch
    jmp .send
.fail:
    lea rdi, [response]
    mov rsi, rdx
    call Response.fail
.send:
    lea rdi, [request]
    call Request.is_head
    mov rdx, rax
    lea rdi, [response]
    mov rsi, rbx
    call Response.send
    pop rbx
    ret

method Connection.serve
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov r12, rsi
    call Connection.allow_waiting
    mov edi, CONNECTION_SECONDS
    call Connection.limit
.next:
    lea rdi, [request]
    mov rsi, r12
    call Request.receive
    mov r13, rax
    cmp qword [request + Request.length], 0
    je .finish
    mov edi, CONNECTION_SECONDS
    call Connection.limit
    test r13, r13
    jnz .last
    lea rdi, [request]
    call Request.is_persistent
    test eax, eax
    jz .last
    system fork
    test rax, rax
    js .last
    jz .child
    mov rdi, rax
    call Connection.wait
    test eax, eax
    jnz .finish
    call Connection.reset
    mov edi, IDLE_SECONDS
    call Connection.limit
    jmp .next
.child:
    mov edi, CONNECTION_SECONDS
    call Connection.limit
    mov qword [response + Response.persistent], 1
    mov rdi, rbx
    mov rsi, r12
    xor edx, edx
    call Connection.respond
    xor edi, edi
    system exit
.last:
    mov rdi, rbx
    mov rsi, r12
    mov rdx, r13
    call Connection.respond
.finish:
    mov rdi, r12
    call Socket.finish
    pop r13
    pop r12
    pop rbx
    ret
