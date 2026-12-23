%include "asmonly.inc"

%define FORM_CAPACITY 65536
%define HEADERS_END 0x0a0d0a0d

string length_name, "Content-Length"
buffer form, FORM_CAPACITY

section .bss

is_loaded: resq 1

section .text

method Form.expected_length
    sub rsp, 24
    lea rsi, [length_name]
    mov rdx, rsp
    call Request.header
    test eax, eax
    jz .done
    mov rdi, rsp
    call String.parse_number
.done:
    add rsp, 24
    ret

method Form.received_part
    lea rax, [rdi + Request.data]
    mov rcx, [rdi + Request.length]
    add rcx, rax
.next:
    cmp dword [rax], HEADERS_END
    je .found
    inc rax
    jmp .next
.found:
    add rax, 4
    mov rdx, rcx
    sub rdx, rax
    ret

method Form.load
    push rbx
    push r12
    mov rbx, rdi
    call Form.expected_length
    test rax, rax
    jz .done
    cmp rax, FORM_CAPACITY
    ja .done
    mov r12, rax
    mov rdi, rbx
    call Form.received_part
    cmp rdx, r12
    cmova rdx, r12
    mov rsi, rax
    lea rdi, [form]
    call Buffer.append
    mov rdx, r12
    sub rdx, [form + String.length]
    mov rsi, [form + String.data]
    add rsi, [form + String.length]
    mov rdi, [rbx + Request.socket]
    call Socket.read_all
    test eax, eax
    cmovz r12, rax
    mov [form + String.length], r12
.done:
    pop r12
    pop rbx
    ret

method Request.form
    push rbx
    push r12
    mov rbx, rsi
    mov r12, rdx
    cmp qword [is_loaded], 0
    jne .find
    mov qword [is_loaded], 1
    call Form.load
.find:
    lea rdi, [form]
    mov rsi, rbx
    mov rdx, r12
    pop r12
    pop rbx
    jmp Parameter.find
