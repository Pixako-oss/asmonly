%include "asmonly.inc"

string site_name, "Sec-Fetch-Site"
string same_origin, "same-origin"
string no_origin, "none"

section .text

method Request.is_foreign
    push rbx
    sub rsp, 16
    mov rbx, rdi
    call Request.is_readable
    xor eax, 1
    jz .done
    mov rdi, rbx
    lea rsi, [site_name]
    mov rdx, rsp
    call Request.header
    test eax, eax
    jz .done
    mov rdi, rsp
    lea rsi, [same_origin]
    call String.equals
    xor eax, 1
    jz .done
    mov rdi, rsp
    lea rsi, [no_origin]
    call String.equals
    xor eax, 1
.done:
    add rsp, 16
    pop rbx
    ret
