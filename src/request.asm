%include "asmonly.inc"

%define HEADERS_END 0x0a0d0a0d

string method_get, "GET"
string method_head, "HEAD"

section .text

method Request.is_complete
    mov rcx, [rdi + Request.length]
    lea rsi, [rdi + Request.data]
    xor eax, eax
.scan:
    sub rcx, 1
    cmp rcx, 3
    jl .done
    cmp dword [rsi + rcx - 3], HEADERS_END
    jne .scan
    mov eax, 1
.done:
    ret

method Request.receive
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov r12, rsi
    mov [rbx + Request.socket], r12
.read:
    mov rcx, [rbx + Request.length]
    mov edx, REQUEST_CAPACITY
    sub rdx, rcx
    jz .too_large
    lea rsi, [rbx + Request.data + rcx]
    mov rdi, r12
    system read
    test rax, rax
    jle .bad
    add [rbx + Request.length], rax
    mov rdi, rbx
    call Request.is_complete
    test eax, eax
    jz .read
    mov rdi, rbx
    call Request.parse
    test eax, eax
    jz .bad
    xor eax, eax
    jmp .done
.bad:
    lea rax, [Status.bad_request]
    jmp .done
.too_large:
    lea rax, [Status.headers_too_large]
.done:
    pop r13
    pop r12
    pop rbx
    ret

method Request.parse
    push rbx
    push r13
    push r14
    push r15
    mov rbx, rdi
    lea r13, [rbx + Request.data]
    mov rdi, r13
    mov rsi, [rbx + Request.length]
    mov dl, 13
    call String.index
    mov r14, rax
    mov rdi, r13
    mov rsi, r14
    mov dl, " "
    call String.index
    cmp rax, r14
    je .invalid
    mov [rbx + Request.method + String.data], r13
    mov [rbx + Request.method + String.length], rax
    inc rax
    add r13, rax
    sub r14, rax
    mov rdi, r13
    mov rsi, r14
    mov dl, " "
    call String.index
    mov r15, rax
    sub r14, rax
    cmp r14, 9
    jne .invalid
    mov rax, [r13 + r15 + 1]
    mov rcx, "HTTP/1."
    shl rax, 8
    shr rax, 8
    cmp rax, rcx
    jne .invalid
    cmp byte [r13], "/"
    jne .invalid
    mov rdi, rbx
    mov rsi, r13
    mov rdx, r15
    call Request.parse_target
    mov eax, 1
    jmp .done
.invalid:
    xor eax, eax
.done:
    pop r15
    pop r14
    pop r13
    pop rbx
    ret

method Request.parse_target
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx
    mov rdi, r12
    mov rsi, r13
    mov dl, "?"
    call String.index
    mov [rbx + Request.path + String.data], r12
    mov [rbx + Request.path + String.length], rax
    sub r13, rax
    jz .done
    lea rcx, [r12 + rax + 1]
    mov [rbx + Request.query + String.data], rcx
    dec r13
    mov [rbx + Request.query + String.length], r13
.done:
    pop r13
    pop r12
    pop rbx
    ret

method Request.is_head
    add rdi, Request.method
    lea rsi, [method_head]
    jmp String.equals

method Request.is_readable
    push rbx
    mov rbx, rdi
    call Request.is_head
    test eax, eax
    jnz .done
    lea rdi, [rbx + Request.method]
    lea rsi, [method_get]
    call String.equals
.done:
    pop rbx
    ret
