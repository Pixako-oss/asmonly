%include "asmonly.inc"

buffer cookie, 2048

section .data

align 8, db 0
Cookie.secure: dq 0

section .text

%macro part 1+
    lea rdi, [cookie]
    literal rsi, %1
    call Buffer.append_string
%endmacro

method Response.set_cookie
    push rbx
    push r12
    push r13
    push r14
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx
    mov r14, rcx
    lea rdi, [cookie]
    call Buffer.clear
    lea rdi, [cookie]
    mov rsi, r12
    call Buffer.append_string
    part "="
    lea rdi, [cookie]
    mov rsi, r13
    call Buffer.append_string
    part "; Path=/; HttpOnly; SameSite=Lax; Max-Age="
    lea rdi, [cookie]
    mov rsi, r14
    call Buffer.append_number
    cmp qword [Cookie.secure], 0
    je .send
    part "; Secure"
.send:
    mov rdi, rbx
    literal rsi, "Set-Cookie"
    lea rdx, [cookie]
    call Response.header
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

method Response.clear_cookie
    literal rdx, ""
    xor ecx, ecx
    jmp Response.set_cookie
