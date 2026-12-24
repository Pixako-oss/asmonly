%include "asmonly.inc"

string Method.post, "POST"

section .text

method Router.add
    mov rax, [rdi + Router.routes]
    mov [rsi + Route.next], rax
    mov [rdi + Router.routes], rsi
    ret

method Route.accepts
    mov rsi, [rdi + Route.method]
    test rsi, rsi
    jz .readable
    lea rdi, [rdx + Request.method]
    jmp String.equals
.readable:
    mov rdi, rdx
    jmp Request.is_readable

method Router.find
    push rbx
    push r12
    push r13
    push r14
    mov r13, rdi
    mov r12, rsi
    mov rbx, [rdi + Router.routes]
    lea r14, [r13 + Router.fallback]
.next:
    test rbx, rbx
    jz .finish
    lea rdi, [r12 + Request.path]
    mov rsi, [rbx + Route.path]
    call String.equals
    test eax, eax
    jz .advance
    xor r14d, r14d
    mov rdi, rbx
    mov rdx, r12
    call Route.accepts
    test eax, eax
    jnz .found
.advance:
    mov rbx, [rbx + Route.next]
    jmp .next
.found:
    lea r14, [rbx + Route.handler]
.finish:
    xor eax, eax
    test r14, r14
    jz .done
    mov rax, [r14]
.done:
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

method Router.allowed_method
    mov rax, [rdi + Router.routes]
.next:
    push rax
    lea rdi, [rsi + Request.path]
    push rsi
    mov rsi, [rax + Route.path]
    call String.equals
    pop rsi
    pop rcx
    test eax, eax
    mov rax, [rcx + Route.next]
    jz .next
    literal rax, "GET, HEAD"
    cmp qword [rcx + Route.method], 0
    cmovne rax, [rcx + Route.method]
    ret

method Router.is_stateless
    call Router.find
    test rax, rax
    jz .done
    mov rax, [rax + Object.vtable]
    mov rax, [rax + HandlerTable.stateless]
.done:
    ret

method Router.dispatch
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx
    mov rdi, rsi
    call Request.is_foreign
    test eax, eax
    jnz .foreign
    mov rdi, rbx
    mov rsi, r12
    call Router.find
    test rax, rax
    jz .refuse
    mov rdi, rax
    mov rsi, r12
    mov rdx, r13
    invoke HandlerTable.handle
    jmp .done
.foreign:
    mov rdi, r13
    lea rsi, [Status.forbidden]
    call Response.fail
    jmp .done
.refuse:
    mov rdi, rbx
    mov rsi, r12
    call Router.allowed_method
    mov rdi, r13
    literal rsi, "Allow"
    mov rdx, rax
    call Response.header
    mov rdi, r13
    lea rsi, [Status.method_not_allowed]
    call Response.fail
.done:
    pop r13
    pop r12
    pop rbx
    ret
