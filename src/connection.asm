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
iend

section .bss

request: resb Request_size

section .text

method Connection.serve
    push rbx
    push r12
    mov rbx, rdi
    mov r12, rsi
    mov edi, CONNECTION_SECONDS
    system alarm
    lea rdi, [request]
    mov rsi, r12
    call Request.receive
    test rax, rax
    jnz .fail
    mov rdi, rbx
    lea rsi, [request]
    lea rdx, [response]
    call Router.dispatch
    jmp .send
.fail:
    lea rdi, [response]
    mov rsi, rax
    call Response.fail
.send:
    lea rdi, [request]
    call Request.is_head
    mov rdx, rax
    lea rdi, [response]
    mov rsi, r12
    call Response.send
    mov rdi, r12
    call Socket.finish
    pop r12
    pop rbx
    ret
