%include "asmonly.inc"

%define PACKET_CAPACITY 262144
%define PACKET_HEADER 4

buffer outgoing, PACKET_CAPACITY

section .bss

Packet.end: resq 1
sequence: resq 1
incoming: resb PACKET_CAPACITY + 1

section .text

method Packet.begin
    mov qword [sequence], 0

method Packet.resume
    lea rdi, [outgoing]
    call Buffer.clear
    xor edi, edi
    mov esi, PACKET_HEADER

method Packet.integer
    push rdi
    mov rdx, rsi
    mov rsi, rsp
    lea rdi, [outgoing]
    call Buffer.append
    pop rdi
    ret

method Packet.bytes
    mov rdx, rsi
    mov rsi, rdi
    lea rdi, [outgoing]
    jmp Buffer.append

method Packet.terminated
    mov rsi, rdi
    lea rdi, [outgoing]
    call Buffer.append_string
    xor edi, edi
    mov esi, 1
    jmp Packet.integer

method Packet.text
    push rbx
    mov rbx, rdi
    mov rdi, [rbx + String.length]
    call Packet.length
    mov rdi, [rbx + String.data]
    mov rsi, [rbx + String.length]
    pop rbx
    jmp Packet.bytes

method Packet.length
    mov esi, 1
    cmp rdi, 251
    jb Packet.integer
    mov esi, 3
    cmp rdi, 0xffff
    ja .large
    shl rdi, 8
    or rdi, 0xfc
    jmp Packet.integer
.large:
    mov esi, 4
    shl rdi, 8
    or rdi, 0xfd
    jmp Packet.integer

method Packet.send
    xor eax, eax
    cmp qword [outgoing + Buffer.overflow], 0
    jne .done
    mov rsi, [outgoing + String.data]
    mov rdx, [outgoing + String.length]
    lea eax, [edx - PACKET_HEADER]
    mov [rsi], eax
    mov al, [sequence]
    mov [rsi + 3], al
    inc byte [sequence]
    mov rdi, [Database.socket]
    call Socket.write_all
    mov eax, 1
.done:
    ret

method Packet.receive
    push rbx
    lea rsi, [incoming]
    mov rdi, [Database.socket]
    mov edx, PACKET_HEADER
    call Socket.read_all
    test eax, eax
    jz .done
    mov ebx, [incoming]
    mov eax, ebx
    shr eax, 24
    inc eax
    mov [sequence], al
    and ebx, 0xffffff
    xor eax, eax
    test ebx, ebx
    jz .done
    cmp ebx, PACKET_CAPACITY
    ja .done
    mov rdi, [Database.socket]
    lea rsi, [incoming]
    mov rdx, rbx
    call Socket.read_all
    test eax, eax
    jz .done
    lea rax, [incoming]
    mov byte [rax + rbx], 0
    lea rcx, [rax + rbx]
    mov [Packet.end], rcx
.done:
    pop rbx
    ret

method Packet.read_length
    movzx eax, byte [rdi]
    inc rdi
    cmp eax, 251
    jb .done
    mov ecx, 2
    cmp eax, 0xfc
    je .wide
    mov ecx, 3
    cmp eax, 0xfd
    je .wide
    mov ecx, 8
.wide:
    mov rax, [rdi]
    add rdi, rcx
    neg ecx
    lea ecx, [ecx * 8 + 64]
    shl rax, cl
    shr rax, cl
.done:
    mov rdx, rdi
    ret
