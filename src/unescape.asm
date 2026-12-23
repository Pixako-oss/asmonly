%include "asmonly.inc"

section .rodata

escapes: db "bfnrt"
replacements: db 8, 12, 10, 13, 9

section .text

method Json.hex_unit
    push rbx
    push r12
    push r13
    lea rax, [rdi + 4]
    cmp rax, rsi
    ja .invalid
    mov rbx, rdi
    xor r12d, r12d
    mov r13d, 4
.digit:
    mov rdi, rbx
    call Url.hex_digit
    test eax, eax
    js .invalid
    shl r12d, 4
    or r12d, eax
    inc rbx
    dec r13d
    jnz .digit
    mov eax, r12d
    jmp .done
.invalid:
    mov eax, -1
.done:
    pop r13
    pop r12
    pop rbx
    ret

method Json.code_point
    push rbx
    push r12
    push r13
    mov r12, rdi
    mov r13, rsi
    call Json.hex_unit
    test eax, eax
    js .invalid
    add r12, 4
    mov ebx, eax
    and eax, 0xf800
    cmp eax, 0xd800
    jne .done
    lea rax, [r12 + 6]
    cmp rax, r13
    ja .invalid
    cmp word [r12], "\u"
    jne .invalid
    lea rdi, [r12 + 2]
    mov rsi, r13
    call Json.hex_unit
    sub eax, 0xdc00
    cmp eax, 0x3ff
    ja .invalid
    sub ebx, 0xd800
    cmp ebx, 0x3ff
    ja .invalid
    shl ebx, 10
    lea ebx, [ebx + eax + 0x10000]
    add r12, 6
    jmp .done
.invalid:
    mov ebx, 0xfffd
.done:
    mov eax, ebx
    mov rdx, r12
    pop r13
    pop r12
    pop rbx
    ret

method Json.append_code_point
    sub rsp, 24
    lea r8, [rsp + 16]
    mov eax, esi
    cmp eax, 0x80
    jb .ascii
    mov ecx, 0x3f
.continuation:
    mov edx, eax
    and edx, 0x3f
    or edx, 0x80
    dec r8
    mov [r8], dl
    shr eax, 6
    shr ecx, 1
    cmp eax, ecx
    ja .continuation
    not ecx
    add ecx, ecx
    or eax, ecx
.ascii:
    dec r8
    mov [r8], al
    mov rsi, r8
    lea rdx, [rsp + 16]
    sub rdx, r8
    call Buffer.append
    add rsp, 24
    ret

method Json.unescape
    push rbx
    push r12
    push r13
    sub rsp, 16
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx
.next:
    cmp r12, r13
    jae .done
    mov al, [r12]
    inc r12
    cmp al, "\"
    jne .append
    cmp r12, r13
    jae .done
    mov al, [r12]
    inc r12
    cmp al, "u"
    je .unicode
    xor ecx, ecx
    lea rdx, [escapes]
.search:
    cmp al, [rdx + rcx]
    je .replace
    inc ecx
    cmp ecx, 5
    jb .search
    jmp .append
.replace:
    lea rdx, [replacements]
    mov al, [rdx + rcx]
.append:
    mov [rsp], al
    mov rdi, rbx
    mov rsi, rsp
    mov edx, 1
    call Buffer.append
    jmp .next
.unicode:
    mov rdi, r12
    mov rsi, r13
    call Json.code_point
    mov r12, rdx
    mov rdi, rbx
    mov esi, eax
    call Json.append_code_point
    jmp .next
.done:
    add rsp, 16
    pop r13
    pop r12
    pop rbx
    ret
