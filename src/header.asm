%include "asmonly.inc"

string cookie_name, "Cookie"

section .text

method Header.matches
    mov rcx, [rdx + String.length]
    cmp rcx, rsi
    jae .no
    cmp byte [rdi + rcx], ":"
    jne .no
    mov rsi, [rdx + String.data]
.next:
    test rcx, rcx
    jz .yes
    mov al, [rdi + rcx - 1]
    xor al, [rsi + rcx - 1]
    and al, 0xdf
    jnz .no
    dec rcx
    jmp .next
.yes:
    mov eax, 1
    ret
.no:
    xor eax, eax
    ret

method Request.header
    push rbx
    push rbp
    push r12
    push r13
    push r14
    lea rbx, [rdi + Request.data]
    mov r12, [rdi + Request.length]
    mov r13, rsi
    mov r14, rdx
.next:
    mov rdi, rbx
    mov rsi, r12
    mov dl, 10
    call String.index
    mov rbp, rax
    cmp rbp, 1
    jbe .missing
    mov rdi, rbx
    mov rsi, rbp
    mov rdx, r13
    call Header.matches
    test eax, eax
    jnz .found
    add rbx, rbp
    sub r12, rbp
    jz .missing
    inc rbx
    dec r12
    jmp .next
.found:
    mov rcx, [r13 + String.length]
    lea rdi, [rbx + rcx + 1]
    lea rsi, [rbx + rbp]
    call Header.trim
    mov [r14 + String.data], rdi
    sub rsi, rdi
    mov [r14 + String.length], rsi
    mov eax, 1
    jmp .done
.missing:
    xor eax, eax
.done:
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

method Header.trim
.start:
    cmp rdi, rsi
    jae .done
    cmp byte [rdi], " "
    ja .end
    inc rdi
    jmp .start
.end:
    cmp byte [rsi - 1], " "
    ja .done
    dec rsi
    jmp .end
.done:
    ret

method Request.cookie
    push rbx
    push rbp
    push r12
    push r13
    push r14
    sub rsp, 16
    mov r13, rsi
    mov r14, rdx
    lea rsi, [cookie_name]
    mov rdx, rsp
    call Request.header
    test eax, eax
    jz .done
    mov rbx, [rsp + String.data]
    mov r12, [rsp + String.length]
.next:
    test r12, r12
    jz .missing
    mov rdi, rbx
    lea rsi, [rbx + r12]
    call Header.trim
    mov rbx, rdi
    mov r12, rsi
    sub r12, rdi
    mov rsi, r12
    mov dl, ";"
    call String.index
    mov rbp, rax
    mov rcx, [r13 + String.length]
    cmp rcx, rbp
    jae .advance
    cmp byte [rbx + rcx], "="
    jne .advance
    mov rdi, rbx
    mov rsi, [r13 + String.data]
    mov rdx, rcx
    call Memory.equals
    test eax, eax
    jz .advance
    mov rcx, [r13 + String.length]
    lea rdi, [rbx + rcx + 1]
    mov [r14 + String.data], rdi
    sub rbp, rcx
    dec rbp
    mov [r14 + String.length], rbp
    mov eax, 1
    jmp .done
.advance:
    add rbx, rbp
    sub r12, rbp
    jz .missing
    inc rbx
    dec r12
    jmp .next
.missing:
    xor eax, eax
.done:
    add rsp, 16
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
