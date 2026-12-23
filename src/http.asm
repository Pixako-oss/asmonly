%include "asmonly.inc"

%macro argument 2
[section .rodata]
%1: db %2, 0
__SECT__
%endmacro

argument env_path, "/usr/bin/env"
argument curl_name, "curl"
argument curl_ignore, "-q"
argument curl_config, "--config"
argument curl_stdin, "-"

section .rodata

align 8, db 0
arguments: dq env_path, curl_name, curl_ignore, curl_config, curl_stdin, 0

buffer options, 16384

section .text

method Http.begin
    push rbx
    mov rbx, rdi
    lea rdi, [options]
    call Buffer.clear
    lea rdi, [options]
    literal rsi, "silent", 10, "fail", 10, "max-time = 10", 10, 'proto = "=https"', 10
    call Buffer.append_string
    literal rdi, "url"
    mov rsi, rbx
    call Http.option
    pop rbx
    ret

method Http.append_character
    movzx eax, byte [rdi]
    cmp al, " "
    jb .skip
    cmp al, '"'
    je .escape
    cmp al, "\"
    je .escape
    mov rsi, rdi
    mov edx, 1
.append:
    lea rdi, [options]
    call Buffer.append
.skip:
    ret
.escape:
    sub rsp, 8
    mov ah, al
    mov al, "\"
    mov [rsp], ax
    mov rsi, rsp
    mov edx, 2
    call .append
    add rsp, 8
    ret

method Http.option
    push rbx
    push r12
    mov rbx, [rsi + String.data]
    mov r12, [rsi + String.length]
    add r12, rbx
    mov rsi, rdi
    lea rdi, [options]
    call Buffer.append_string
    lea rdi, [options]
    literal rsi, ' = "'
    call Buffer.append_string
.next:
    cmp rbx, r12
    jae .done
    mov rdi, rbx
    call Http.append_character
    inc rbx
    jmp .next
.done:
    lea rdi, [options]
    literal rsi, '"', 10
    call Buffer.append_string
    pop r12
    pop rbx
    ret

method Http.send
    push rbx
    mov rbx, rdi
    xor eax, eax
    cmp qword [options + Buffer.overflow], 0
    jne .done
    lea rdi, [arguments]
    lea rsi, [options]
    mov rdx, rbx
    call Process.run
    test eax, eax
    setz al
    movzx eax, al
.done:
    pop rbx
    ret
