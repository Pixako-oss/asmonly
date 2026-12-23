%include "asmonly.inc"

section .text

method Url.hex_digit
    movzx eax, byte [rdi]
    sub eax, "0"
    cmp eax, 9
    jbe .done
    movzx eax, byte [rdi]
    or eax, 0x20
    sub eax, "a" - 10
    cmp eax, 10
    jb .invalid
    cmp eax, 15
    jbe .done
.invalid:
    mov eax, -1
.done:
    ret

method Url.escape_value
    push rbx
    call Url.hex_digit
    mov ebx, eax
    inc rdi
    call Url.hex_digit
    shl ebx, 4
    or eax, ebx
    pop rbx
    ret

method Url.decode
    push rbx
    push r12
    push r13
    sub rsp, 16
    mov rbx, rdi
    mov r12, rsi
    lea r13, [rsi + rdx]
.next:
    cmp r12, r13
    jae .done
    mov al, [r12]
    inc r12
    cmp al, "+"
    je .space
    cmp al, "%"
    jne .append
    mov rcx, r13
    sub rcx, r12
    cmp rcx, 2
    jb .append
    mov rdi, r12
    call Url.escape_value
    test eax, eax
    js .percent
    add r12, 2
    jmp .append
.percent:
    mov al, "%"
    jmp .append
.space:
    mov al, " "
.append:
    mov [rsp], al
    mov rdi, rbx
    mov rsi, rsp
    mov edx, 1
    call Buffer.append
    jmp .next
.done:
    add rsp, 16
    pop r13
    pop r12
    pop rbx
    ret

method Url.is_unreserved
    movzx eax, byte [rdi]
    mov ecx, eax
    or ecx, 0x20
    sub ecx, "a"
    cmp ecx, 26
    jb .yes
    lea ecx, [eax - "0"]
    cmp ecx, 10
    jb .yes
    cmp al, "-"
    je .yes
    cmp al, "."
    je .yes
    cmp al, "_"
    je .yes
    cmp al, "~"
    je .yes
    xor eax, eax
    ret
.yes:
    mov eax, 1
    ret

method Url.encode
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov r12, [rsi + String.data]
    mov r13, [rsi + String.length]
    add r13, r12
.next:
    cmp r12, r13
    jae .done
    mov rdi, r12
    call Url.is_unreserved
    test eax, eax
    jnz .plain
    mov rdi, rbx
    literal rsi, "%"
    call Buffer.append_string
    mov rdi, rbx
    mov rsi, r12
    mov edx, 1
    call Hex.encode
    jmp .advance
.plain:
    mov rdi, rbx
    mov rsi, r12
    mov edx, 1
    call Buffer.append
.advance:
    inc r12
    jmp .next
.done:
    pop r13
    pop r12
    pop rbx
    ret
