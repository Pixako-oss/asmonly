%include "asmonly.inc"

%define ESCAPED_CHARACTERS (1 << '"') | (1 << '&') | (1 << "'") | (1 << '<') | (1 << '>')

struc Entity
    .character resq 1
    .replacement resq 1
endstruc

string entity_ampersand, "&amp;"
string entity_less, "&lt;"
string entity_greater, "&gt;"
string entity_quote, "&quot;"
string entity_apostrophe, "&#39;"

section .rodata

align 8, db 0
entities: dq "&", entity_ampersand, "<", entity_less, ">", entity_greater, '"', entity_quote, "'", entity_apostrophe
entities_end:

section .text

method Buffer.append
    mov rcx, [rdi + String.length]
    mov rax, [rdi + Buffer.capacity]
    sub rax, rcx
    cmp rdx, rax
    ja .overflow
    add [rdi + String.length], rdx
    mov rdi, [rdi + String.data]
    add rdi, rcx
    cmp rdx, 16
    ja .long
    cmp rdx, 8
    jae .eight
    cmp rdx, 4
    jae .four
    test rdx, rdx
    jz .done
    movzx eax, byte [rsi]
    movzx ecx, byte [rsi + rdx - 1]
    mov r8, rdx
    shr r8, 1
    movzx r9d, byte [rsi + r8]
    mov [rdi + r8], r9b
    mov [rdi], al
    mov [rdi + rdx - 1], cl
.done:
    ret
.four:
    mov eax, [rsi]
    mov ecx, [rsi + rdx - 4]
    mov [rdi], eax
    mov [rdi + rdx - 4], ecx
    ret
.eight:
    mov rax, [rsi]
    mov rcx, [rsi + rdx - 8]
    mov [rdi], rax
    mov [rdi + rdx - 8], rcx
    ret
.long:
    mov rcx, rdx
    rep movsb
    ret
.overflow:
    mov qword [rdi + Buffer.overflow], 1
    ret

method Buffer.append_string
    mov rdx, [rsi + String.length]
    mov rsi, [rsi + String.data]
    jmp Buffer.append

method Buffer.append_escaped_character
    movzx eax, byte [rsi]
    lea rcx, [entities]
    lea r8, [entities_end]
.search:
    cmp [rcx + Entity.character], rax
    je .replace
    add rcx, Entity_size
    cmp rcx, r8
    jb .search
    ret
.replace:
    mov rsi, [rcx + Entity.replacement]
    jmp Buffer.append_string

method Buffer.plain_length
    mov rcx, ESCAPED_CHARACTERS
    mov rdx, rdi
.next:
    cmp rdx, rsi
    jae .done
    movzx eax, byte [rdx]
    cmp eax, 63
    ja .advance
    bt rcx, rax
    jc .done
.advance:
    inc rdx
    jmp .next
.done:
    sub rdx, rdi
    ret

method Buffer.append_escaped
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
    mov rsi, r13
    call Buffer.plain_length
    mov rdi, rbx
    mov rsi, r12
    add r12, rdx
    call Buffer.append
    cmp r12, r13
    jae .done
    mov rdi, rbx
    mov rsi, r12
    call Buffer.append_escaped_character
    inc r12
    jmp .next
.done:
    pop r13
    pop r12
    pop rbx
    ret

method Buffer.append_number
    sub rsp, 40
    mov rax, rsi
    lea rsi, [rsp + 32]
    mov ecx, 10
.digit:
    xor edx, edx
    div rcx
    add dl, "0"
    dec rsi
    mov [rsi], dl
    test rax, rax
    jnz .digit
    lea rdx, [rsp + 32]
    sub rdx, rsi
    call Buffer.append
    add rsp, 40
    ret

method Buffer.clear
    mov qword [rdi + String.length], 0
    mov qword [rdi + Buffer.overflow], 0
    ret
