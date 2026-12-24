%include "asmonly.inc"

%macro content_type 2
string %1, %2
%endmacro

content_type ContentType.html, "text/html; charset=utf-8"
content_type ContentType.css, "text/css; charset=utf-8"
content_type ContentType.plain, "text/plain; charset=utf-8"

buffer headers, 8192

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

method Response.is_safe
    mov rcx, [rdi + String.length]
    mov rsi, [rdi + String.data]
.next:
    test rcx, rcx
    jz .safe
    cmp byte [rsi + rcx - 1], " "
    jb .unsafe
    dec rcx
    jmp .next
.safe:
    mov eax, 1
    ret
.unsafe:
    xor eax, eax
    ret

method Response.header
    push rbx
    push r12
    push r13
    mov rbx, [rdi + Response.headers]
    mov r12, rsi
    mov r13, rdx
    mov rdi, rdx
    call Response.is_safe
    test eax, eax
    jz .refuse
    mov rdi, rbx
    mov rsi, r12
    call Buffer.append_string
    mov rdi, rbx
    literal rsi, ": "
    call Buffer.append_string
    mov rdi, rbx
    mov rsi, r13
    call Buffer.append_string
    mov rdi, rbx
    literal rsi, 13, 10
    call Buffer.append_string
    jmp .done
.refuse:
    mov qword [rbx + Buffer.overflow], 1
.done:
    pop r13
    pop r12
    pop rbx
    ret

method Response.redirect
    push rbx
    push r12
    mov rbx, rdi
    mov r12, rsi
    lea rsi, [Status.see_other]
    call Response.fail
    mov rdi, rbx
    literal rsi, "Location"
    mov rdx, r12
    call Response.header
    mov rdi, rbx
    literal rsi, "Cache-Control"
    literal rdx, "no-store"
    call Response.header
    pop r12
    pop rbx
    ret

method Response.build_headers
    push rbx
    mov rbx, rdi
    lea rdi, [headers]
    call Buffer.clear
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
    header 13, 10
    lea rdi, [headers]
    mov rsi, [rbx + Response.headers]
    call Buffer.append_string
    header "X-Content-Type-Options: nosniff", 13, 10, "X-Frame-Options: DENY", 13, 10, "Referrer-Policy: strict-origin-when-cross-origin", 13, 10, "Connection: "
    literal rsi, "close"
    literal rax, "keep-alive"
    cmp qword [rbx + Response.persistent], 0
    cmovne rsi, rax
    lea rdi, [headers]
    call Buffer.append_string
    header 13, 10, 13, 10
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
    mov rcx, [rbx + Response.headers]
    mov rax, [rax + Buffer.overflow]
    or rax, [rcx + Buffer.overflow]
    jz .build
    mov rdi, rcx
    call Buffer.clear
    mov rdi, rbx
    lea rsi, [Status.server_error]
    call Response.fail
.build:
    mov rdi, rbx
    call Response.build_headers
    mov rdi, r12
    mov rsi, [headers + String.data]
    mov rdx, [headers + String.length]
    mov rax, [rbx + Response.body]
    test r13, r13
    jnz .headers_only
    cmp qword [rax + String.length], 0
    je .headers_only
    call Socket.hold
    mov rax, [rbx + Response.body]
    mov rdi, r12
    mov rsi, [rax + String.data]
    mov rdx, [rax + String.length]
.headers_only:
    call Socket.write_all
    pop r13
    pop r12
    pop rbx
    ret
