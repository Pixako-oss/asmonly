%include "asmonly.inc"

string connection_name, "Connection"
string length_name, "Content-Length"
string encoding_name, "Transfer-Encoding"
string keep_alive, "keep-alive"

section .text

method Persistence.is_current_version
    push rbx
    lea rbx, [rdi + Request.data]
    mov rsi, [rdi + Request.length]
    mov rdi, rbx
    mov dl, 13
    call String.index
    cmp byte [rbx + rax - 1], "1"
    sete al
    movzx eax, al
    pop rbx
    ret

method Persistence.has_body
    push rbx
    sub rsp, 16
    mov rbx, rdi
    lea rsi, [length_name]
    mov rdx, rsp
    call Request.header
    test eax, eax
    jnz .done
    mov rdi, rbx
    lea rsi, [encoding_name]
    mov rdx, rsp
    call Request.header
    test eax, eax
    jnz .done
    mov rdi, rbx
    call Form.received_part
    mov rax, rdx
.done:
    add rsp, 16
    pop rbx
    ret

method Persistence.is_wanted
    sub rsp, 24
    lea rsi, [connection_name]
    mov rdx, rsp
    call Request.header
    xor eax, 1
    jnz .done
    mov rdi, rsp
    lea rsi, [keep_alive]
    call String.equals
.done:
    add rsp, 24
    ret

method Request.is_persistent
    push rbx
    mov rbx, rdi
    call Request.is_readable
    test eax, eax
    jz .done
    mov rdi, rbx
    call Persistence.is_current_version
    test eax, eax
    jz .done
    mov rdi, rbx
    call Persistence.has_body
    test rax, rax
    mov eax, 0
    jnz .done
    mov rdi, rbx
    call Persistence.is_wanted
.done:
    pop rbx
    ret
