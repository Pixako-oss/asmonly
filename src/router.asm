%include "asmonly.inc"

section .text

method Router.add
    mov rax, [rdi + Router.routes]
    mov [rsi + Route.next], rax
    mov [rdi + Router.routes], rsi
    ret

method Router.find
    push rbx
    push r12
    push r13
    mov r13, rdi
    mov r12, rsi
    mov rbx, [rdi + Router.routes]
.next:
    test rbx, rbx
    jz .fallback
    lea rdi, [r12 + Request.path]
    mov rsi, [rbx + Route.path]
    call String.equals
    test eax, eax
    jnz .found
    mov rbx, [rbx + Route.next]
    jmp .next
.found:
    mov rax, [rbx + Route.handler]
    jmp .done
.fallback:
    mov rax, [r13 + Router.fallback]
.done:
    pop r13
    pop r12
    pop rbx
    ret

method Router.dispatch
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx
    mov rdi, r12
    call Request.is_readable
    test eax, eax
    jz .refuse
    mov rdi, rbx
    mov rsi, r12
    call Router.find
    mov rdi, rax
    mov rsi, r12
    mov rdx, r13
    invoke HandlerTable.handle
    jmp .done
.refuse:
    mov rdi, r13
    lea rsi, [Status.method_not_allowed]
    call Response.fail
.done:
    pop r13
    pop r12
    pop rbx
    ret
