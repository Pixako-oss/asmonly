%include "asmonly.inc"

%define DAY_SECONDS 86400
%define ERA_DAYS 146097
%define EPOCH_OFFSET 719468

section .text

method Date.split
    xor edx, edx
    mov rax, rdi
    mov ecx, DAY_SECONDS
    div rcx
    add rax, EPOCH_OFFSET
    xor edx, edx
    mov ecx, ERA_DAYS
    div rcx
    imul r8, rax, 400
    mov r9, rdx
    mov rax, r9
    xor edx, edx
    mov ecx, 1460
    div rcx
    mov r10, r9
    sub r10, rax
    mov rax, r9
    xor edx, edx
    mov ecx, 36524
    div rcx
    add r10, rax
    mov rax, r9
    xor edx, edx
    mov ecx, ERA_DAYS - 1
    div rcx
    sub r10, rax
    mov rax, r10
    xor edx, edx
    mov ecx, 365
    div rcx
    add r8, rax
    imul r10, rax, 365
    sub r9, r10
    mov rcx, rax
    shr rcx, 2
    sub r9, rcx
    xor edx, edx
    mov ecx, 100
    div rcx
    add r9, rax
    lea rax, [r9 + r9 * 4 + 2]
    xor edx, edx
    mov ecx, 153
    div rcx
    mov r10, rax
    imul rax, rax, 153
    add rax, 2
    xor edx, edx
    mov ecx, 5
    div rcx
    sub r9, rax
    inc r9
    add r10, 3
    cmp r10, 12
    jbe .done
    sub r10, 12
    inc r8
.done:
    ret

method Date.append_part
    push rbx
    push r12
    mov rbx, rdi
    mov r12, rsi
    mov rsi, rdx
    call Buffer.append_string
    cmp r12, 10
    jae .number
    mov rdi, rbx
    literal rsi, "0"
    call Buffer.append_string
.number:
    mov rdi, rbx
    mov rsi, r12
    call Buffer.append_number
    pop r12
    pop rbx
    ret

%macro part 2
    mov rdi, rbx
    mov rsi, %1
    literal rdx, %2
    call Date.append_part
%endmacro

method Date.append
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi
    mov r12, rsi
    mov rdi, rsi
    call Date.split
    mov r13, r8
    mov r14, r10
    mov r15, r9
    part r13, ""
    part r14, "-"
    part r15, "-"
    mov rax, r12
    xor edx, edx
    mov ecx, DAY_SECONDS
    div rcx
    mov rax, rdx
    xor edx, edx
    mov ecx, 3600
    div rcx
    mov r13, rax
    mov rax, rdx
    xor edx, edx
    mov ecx, 60
    div rcx
    mov r14, rax
    part r13, " "
    part r14, ":"
    mov rdi, rbx
    literal rsi, " UTC"
    call Buffer.append_string
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
