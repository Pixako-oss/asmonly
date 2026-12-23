%include "asmonly.inc"

buffer env_file, 16384

section .bss

Env.block: resq 1

section .text

method Env.load
    mov rax, [rdi]
    lea rax, [rdi + rax * 8 + 16]
    mov [Env.block], rax
    mov rdi, rsi
    lea rsi, [env_file]
    jmp File.read

method Env.match
    push rbx
    push r12
    push r13
    push r14
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx
    mov r14, rcx
    mov rcx, [r13 + String.length]
    cmp rcx, r12
    jae .different
    cmp byte [rbx + rcx], "="
    jne .different
    mov rsi, [r13 + String.data]
    mov rdx, rcx
    call Memory.equals
    test eax, eax
    jz .done
    mov rcx, [r13 + String.length]
    lea rdi, [rbx + rcx + 1]
    mov rsi, r12
    sub rsi, rcx
    dec rsi
    mov rdx, r14
    call Env.trim
    jmp .done
.different:
    xor eax, eax
.done:
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

method Env.trim
    test rsi, rsi
    jz .empty
    cmp byte [rdi + rsi - 1], " "
    ja .quotes
    dec rsi
    jmp Env.trim
.quotes:
    mov al, [rdi]
    cmp al, '"'
    je .quoted
    cmp al, "'"
    jne .store
.quoted:
    cmp rsi, 2
    jb .store
    cmp [rdi + rsi - 1], al
    jne .store
    inc rdi
    sub rsi, 2
    jz .empty
.store:
    mov [rdx + String.data], rdi
    mov [rdx + String.length], rsi
    mov eax, 1
    ret
.empty:
    xor eax, eax
    ret

method Env.find_in_block
    push rbx
    push r12
    push r13
    mov rbx, [Env.block]
    mov r12, rdi
    mov r13, rsi
    test rbx, rbx
    jz .missing
.next:
    mov rdi, [rbx]
    test rdi, rdi
    jz .missing
    mov rsi, -1
    xor edx, edx
    call String.index
    mov rdi, [rbx]
    mov rsi, rax
    mov rdx, r12
    mov rcx, r13
    call Env.match
    add rbx, 8
    test eax, eax
    jz .next
    jmp .done
.missing:
    xor eax, eax
.done:
    pop r13
    pop r12
    pop rbx
    ret

method Env.find_in_file
    push rbx
    push rbp
    push r12
    push r13
    push r14
    mov r13, rdi
    mov r14, rsi
    mov rbx, [env_file + String.data]
    mov r12, [env_file + String.length]
.next:
    test r12, r12
    jz .missing
    mov rdi, rbx
    mov rsi, r12
    mov dl, 10
    call String.index
    mov rbp, rax
    mov rdi, rbx
    mov rsi, rbp
    mov rdx, r13
    mov rcx, r14
    call Env.match
    test eax, eax
    jnz .done
    add rbx, rbp
    sub r12, rbp
    jz .missing
    inc rbx
    dec r12
    jmp .next
.missing:
    xor eax, eax
.done:
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

method Env.get
    push rbx
    push r12
    mov rbx, rdi
    mov r12, rsi
    call Env.find_in_block
    test eax, eax
    jnz .done
    mov rdi, rbx
    mov rsi, r12
    call Env.find_in_file
.done:
    pop r12
    pop rbx
    ret
