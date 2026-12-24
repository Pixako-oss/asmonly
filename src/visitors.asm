%include "asmonly.inc"

struc Visitor
    .process resq 1
    .address resq 1
endstruc

section .bss

visitors: resb Visitor_size * CONNECTION_LIMIT
visitor_count: resq 1

section .text

method Visitors.add
    mov rax, [visitor_count]
    inc qword [visitor_count]
    shl rax, 4
    lea rcx, [visitors]
    mov [rcx + rax + Visitor.process], rdi
    mov [rcx + rax + Visitor.address], rsi
    ret

method Visitors.remove
    lea rcx, [visitors]
    mov rdx, [visitor_count]
    shl rdx, 4
    add rdx, rcx
.next:
    cmp rcx, rdx
    jae .done
    cmp [rcx + Visitor.process], rdi
    je .found
    add rcx, Visitor_size
    jmp .next
.found:
    assign rcx, rdx - Visitor_size
    dec qword [visitor_count]
.done:
    ret

method Visitors.collect
.next:
    mov rdi, -1
    xor esi, esi
    xor r10d, r10d
    xor edx, edx
    mov eax, WNOHANG
    cmp qword [visitor_count], CONNECTION_LIMIT
    cmovb edx, eax
    system wait4
    test rax, rax
    jle .done
    mov rdi, rax
    call Visitors.remove
    jmp .next
.done:
    ret

method Visitors.is_allowed
    push rbx
    mov rbx, rdi
    call Address.is_private
    test eax, eax
    jnz .done
    lea rcx, [visitors]
    mov rdx, [visitor_count]
    xor r8d, r8d
.next:
    test rdx, rdx
    jz .finish
    cmp [rcx + Visitor.address], rbx
    sete al
    movzx eax, al
    add r8d, eax
    add rcx, Visitor_size
    dec rdx
    jmp .next
.finish:
    xor eax, eax
    cmp r8d, ADDRESS_LIMIT
    setb al
.done:
    pop rbx
    ret
