%include "asmonly.inc"

%define BODY_CAPACITY 262144
%define TRANSFER_SHIFT 14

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

method Connection.renew
    lea rax, [Status.ok]
    mov [response + Response.status], rax
    lea rax, [body]
    mov [response + Response.body], rax
    mov qword [response + Response.persistent], 0
    lea rdi, [extra_headers]
    jmp Buffer.clear

method Connection.limit_sending
    mov rax, [response + Response.body]
    mov rdi, [rax + String.length]
    shr rdi, TRANSFER_SHIFT
    add edi, CONNECTION_SECONDS
    jmp Connection.limit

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
    call Connection.limit_sending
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
    mov rdi, rbx
    lea rsi, [request]
    call Router.is_stateless
    test rax, rax
    jnz .respond
    system fork
    test rax, rax
    js .last
    jz .child
    mov rdi, rax
    call Connection.wait
    test eax, eax
    jnz .finish
.wait:
    call Connection.reset
    mov edi, IDLE_SECONDS
    call Connection.limit
    jmp .next
.respond:
    mov qword [response + Response.persistent], 1
    mov rdi, rbx
    mov rsi, r12
    xor edx, edx
    call Connection.respond
    call Connection.renew
    jmp .wait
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
    mov edi, FINISH_SECONDS
    call Connection.limit
    mov rdi, r12
    call Socket.finish
    pop r13
    pop r12
    pop rbx
    ret
