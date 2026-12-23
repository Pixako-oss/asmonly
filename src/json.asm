%include "asmonly.inc"

section .text

method Json.string_end
.next:
    cmp rdi, rsi
    jae .done
    mov al, [rdi]
    cmp al, '"'
    je .done
    inc rdi
    cmp al, "\"
    jne .next
    inc rdi
    jmp .next
.done:
    mov rax, rdi
    cmp rax, rsi
    cmova rax, rsi
    ret

method Json.skip_spaces
.next:
    cmp rdi, rsi
    jae .done
    cmp byte [rdi], " "
    ja .done
    inc rdi
    jmp .next
.done:
    mov rax, rdi
    ret

method Json.find
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12, [rdi + String.data]
    mov r13, [rdi + String.length]
    add r13, r12
    mov r14, rsi
    xor r15d, r15d
.next:
    cmp r12, r13
    jae .missing
    mov al, [r12]
    inc r12
    cmp al, '"'
    je .string
    cmp al, "{"
    je .enter
    cmp al, "["
    je .enter
    cmp al, "}"
    je .leave
    cmp al, "]"
    jne .next
.leave:
    dec r15d
    jmp .next
.enter:
    inc r15d
    jmp .next
.string:
    mov rbx, r12
    mov rdi, r12
    mov rsi, r13
    call Json.string_end
    cmp rax, r13
    jae .missing
    lea r12, [rax + 1]
    cmp r15d, 1
    jne .next
    mov rdi, r12
    mov rsi, r13
    call Json.skip_spaces
    cmp rax, r13
    jae .missing
    cmp byte [rax], ":"
    jne .next
    lea rdi, [rax + 1]
    lea rdx, [r12 - 1]
    sub rdx, rbx
    mov r12, rdi
    cmp rdx, [r14 + String.length]
    jne .next
    mov rdi, rbx
    mov rsi, [r14 + String.data]
    call Memory.equals
    test eax, eax
    jz .next
    mov rdi, r12
    mov rsi, r13
    call Json.skip_spaces
    mov rdx, r13
    jmp .done
.missing:
    xor eax, eax
.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

method Json.text
    push rbx
    push r12
    mov rbx, rdx
    call Json.find
    test rax, rax
    jz .missing
    cmp rax, rdx
    jae .missing
    cmp byte [rax], '"'
    jne .missing
    lea r12, [rax + 1]
    mov rdi, r12
    mov rsi, rdx
    call Json.string_end
    mov rdi, rbx
    mov rsi, r12
    mov rdx, rax
    call Json.unescape
    mov eax, 1
    jmp .done
.missing:
    xor eax, eax
.done:
    pop r12
    pop rbx
    ret
