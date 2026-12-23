%include "asmonly.inc"

%define DNS_PORT 53
%define DNS_ATTEMPTS 3
%define DNS_SIZE 512
%define TYPE_ADDRESS 0x0100

struc DnsHeader
    .identifier resw 1
    .flags resw 1
    .questions resw 1
    .answers resw 1
    .authorities resw 1
    .additional resw 1
endstruc

struc DnsRecord
    .type resw 1
    .class resw 1
    .lifetime resd 1
    .length resw 1
    .data:
endstruc

string localhost, "localhost"
string configuration_path, "/etc/resolv.conf"
string nameserver, "nameserver "
buffer configuration, 4096
buffer query, DNS_SIZE

section .rodata

align 8, db 0
receive_timeout: dq 2, 0

section .bss

reply: resb DNS_SIZE

section .text

method Resolver.find_server
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 24
    mov r14, rdi
    lea rdi, [configuration]
    call Buffer.clear
    lea rdi, [configuration_path]
    lea rsi, [configuration]
    call File.read
    mov rbx, [configuration + String.data]
    mov r12, [configuration + String.length]
.next:
    test r12, r12
    jz .missing
    mov rdi, rbx
    mov rsi, r12
    mov dl, 10
    call String.index
    mov r13, rax
    mov [rsp + String.data], rbx
    mov [rsp + String.length], r13
    mov rdi, rsp
    lea rsi, [nameserver]
    call String.starts_with
    test eax, eax
    jz .advance
    mov rax, [nameserver + String.length]
    add [rsp + String.data], rax
    sub [rsp + String.length], rax
    mov rdi, rsp
    mov rsi, r14
    call Address.parse
    test eax, eax
    jnz .done
.advance:
    add rbx, r13
    sub r12, r13
    jz .missing
    inc rbx
    dec r12
    jmp .next
.missing:
    xor eax, eax
.done:
    add rsp, 24
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

method Resolver.append_label
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    mov r12, rsi
    mov [rsp], r12b
    lea rdi, [query]
    mov rsi, rsp
    mov edx, 1
    call Buffer.append
    lea rdi, [query]
    mov rsi, rbx
    mov rdx, r12
    call Buffer.append
    add rsp, 8
    pop r12
    pop rbx
    ret

method Resolver.build_query
    push rbx
    push r12
    push r13
    mov rbx, [rdi + String.data]
    mov r12, [rdi + String.length]
    lea rdi, [query]
    call Buffer.clear
    lea rdi, [query]
    literal rsi, 0, 0, 1, 0, 0, 1, 0, 0, 0, 0, 0, 0
    call Buffer.append_string
    mov rdi, [query + String.data]
    mov esi, 2
    call Random.fill
.next:
    mov rdi, rbx
    mov rsi, r12
    mov dl, "."
    call String.index
    mov r13, rax
    dec rax
    cmp rax, 63
    jae .invalid
    mov rdi, rbx
    mov rsi, r13
    call Resolver.append_label
    add rbx, r13
    sub r12, r13
    jz .finish
    inc rbx
    dec r12
    jnz .next
.finish:
    lea rdi, [query]
    literal rsi, 0, 0, 1, 0, 1
    call Buffer.append_string
    mov eax, 1
    sub rax, [query + Buffer.overflow]
    jmp .done
.invalid:
    xor eax, eax
.done:
    pop r13
    pop r12
    pop rbx
    ret

method Resolver.exchange
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov r12d, DNS_ATTEMPTS
.attempt:
    mov rdi, rbx
    mov rsi, [query + String.data]
    mov rdx, [query + String.length]
    system write
    mov rdi, rbx
    lea rsi, [reply]
    mov edx, DNS_SIZE
    system read
    cmp rax, DnsHeader_size
    jl .retry
    mov rdx, [query + String.data]
    mov cx, [rdx]
    cmp cx, [reply + DnsHeader.identifier]
    je .done
.retry:
    dec r12d
    jnz .attempt
    xor eax, eax
.done:
    pop r13
    pop r12
    pop rbx
    ret

method Resolver.skip_name
.label:
    cmp rdi, rsi
    jae .done
    movzx eax, byte [rdi]
    inc rdi
    test eax, eax
    jz .done
    cmp eax, 0xc0
    jae .pointer
    add rdi, rax
    jmp .label
.pointer:
    inc rdi
.done:
    ret

method Resolver.read_reply
    push rbx
    push r12
    mov r12, rdi
    lea rax, [reply]
    add rsi, rax
    movzx ebx, word [reply + DnsHeader.answers]
    xchg bl, bh
    lea rdi, [reply]
    add rdi, [query + String.length]
.answer:
    test ebx, ebx
    jz .missing
    call Resolver.skip_name
    lea rax, [rdi + DnsRecord.data + 4]
    cmp rax, rsi
    ja .missing
    movzx ecx, word [rdi + DnsRecord.length]
    xchg cl, ch
    cmp word [rdi + DnsRecord.type], TYPE_ADDRESS
    jne .skip
    cmp ecx, 4
    je .found
.skip:
    lea rdi, [rdi + rcx + DnsRecord.data]
    dec ebx
    jmp .answer
.found:
    mov eax, [rdi + DnsRecord.data]
    mov [r12], eax
    mov eax, 1
    jmp .done
.missing:
    xor eax, eax
.done:
    pop r12
    pop rbx
    ret

method Resolver.ask
    push rbx
    push r12
    push r13
    mov r12, rdi
    mov edi, esi
    mov esi, DNS_PORT
    mov edx, SOCK_DGRAM
    call Socket.connect
    test rax, rax
    js .failed
    mov rbx, rax
    mov rdi, rbx
    mov esi, SOL_SOCKET
    mov edx, SO_RCVTIMEO
    lea r10, [receive_timeout]
    mov r8d, 16
    system setsockopt
    mov rdi, rbx
    call Resolver.exchange
    mov r13, rax
    mov rdi, rbx
    system close
    test r13, r13
    jz .failed
    mov rdi, r12
    mov rsi, r13
    call Resolver.read_reply
    jmp .done
.failed:
    xor eax, eax
.done:
    pop r13
    pop r12
    pop rbx
    ret

method Resolver.resolve
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    mov r12, rsi
    call Address.parse
    test eax, eax
    jnz .done
    mov rdi, rbx
    lea rsi, [localhost]
    call String.equals
    test eax, eax
    jnz .local
    mov rdi, rbx
    call Resolver.build_query
    test eax, eax
    jz .done
    mov rdi, rsp
    call Resolver.find_server
    test eax, eax
    jz .done
    mov rdi, r12
    mov esi, [rsp]
    call Resolver.ask
    jmp .done
.local:
    mov dword [r12], LOOPBACK
    mov eax, 1
.done:
    add rsp, 8
    pop r12
    pop rbx
    ret
