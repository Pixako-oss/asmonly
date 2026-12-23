%include "asmonly.inc"

%macro content_type 2
string %1, %2
%endmacro

content_type ContentType.html, "text/html; charset=utf-8"
content_type ContentType.css, "text/css; charset=utf-8"
content_type ContentType.plain, "text/plain; charset=utf-8"

buffer headers, 1024

%macro header 1+
    lea rdi, [headers]
    literal rsi, %1
    call Buffer.append_string
%endmacro

section .text

method Response.write
    mov rdi, [rdi + Response.body]
    jmp Buffer.append_string

method Response.write_escaped
    mov rdi, [rdi + Response.body]
    jmp Buffer.append_escaped

method Response.fail
    push rbx
    push r12
    mov rbx, rdi
    mov r12, rsi
    mov [rbx + Response.status], r12
    lea rax, [ContentType.plain]
    mov [rbx + Response.type], rax
    mov rdi, [rbx + Response.body]
    call Buffer.clear
    mov rdi, rbx
    mov rsi, r12
    call Response.write
    pop r12
    pop rbx
    ret

method Response.build_headers
    push rbx
    mov rbx, rdi
    header "HTTP/1.1 "
    lea rdi, [headers]
    mov rsi, [rbx + Response.status]
    call Buffer.append_string
    header 13, 10, "Content-Type: "
    lea rdi, [headers]
    mov rsi, [rbx + Response.type]
    call Buffer.append_string
    header 13, 10, "Content-Length: "
    lea rdi, [headers]
    mov rsi, [rbx + Response.body]
    mov rsi, [rsi + String.length]
    call Buffer.append_number
    lea rax, [Status.method_not_allowed]
    cmp [rbx + Response.status], rax
    jne .finish
    header 13, 10, "Allow: GET, HEAD"
.finish:
    header 13, 10, "X-Content-Type-Options: nosniff", 13, 10, "Connection: close", 13, 10, 13, 10
    pop rbx
    ret

method Response.send
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx
    mov rax, [rbx + Response.body]
    cmp qword [rax + Buffer.overflow], 0
    je .build
    lea rsi, [Status.server_error]
    call Response.fail
.build:
    mov rdi, rbx
    call Response.build_headers
    mov rdi, r12
    mov rsi, [headers + String.data]
    mov rdx, [headers + String.length]
    call Socket.write_all
    test r13, r13
    jnz .done
    mov rax, [rbx + Response.body]
    mov rdi, r12
    mov rsi, [rax + String.data]
    mov rdx, [rax + String.length]
    call Socket.write_all
.done:
    pop r13
    pop r12
    pop rbx
    ret
