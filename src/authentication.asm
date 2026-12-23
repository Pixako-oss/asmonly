%include "asmonly.inc"

%define NONCE_SIZE 20
%define PLUGIN_NATIVE 0
%define PLUGIN_SHA2 1
%define FAST_ACCEPTED 3
%define FULL_REQUIRED 4
%define REQUEST_KEY 2
%define MORE_DATA 1
%define SWITCH 0xfe
%define CAPABILITIES 0x0008a209

string native_name, "mysql_native_password"
string sha2_name, "caching_sha2_password"

buffer secret, 256

section .bss

password: resb String_size
nonce: resb NONCE_SIZE
alignment: resb 12
stage: resb SHA256_SIZE + NONCE_SIZE
padded: resb 512
encrypted: resb 512

section .text

method Authentication.native
    push rbx
    push r12
    sub rsp, 32
    mov rbx, rdi
    mov rdi, [password + String.data]
    mov rsi, [password + String.length]
    mov rdx, rbx
    call Sha1.hash
    mov rdi, rbx
    mov esi, SHA1_SIZE
    lea rdx, [stage + NONCE_SIZE]
    call Sha1.hash
    movups xmm0, [nonce]
    movups [stage], xmm0
    mov eax, [nonce + 16]
    mov [stage + 16], eax
    lea rdi, [stage]
    mov esi, NONCE_SIZE + SHA1_SIZE
    mov rdx, rsp
    call Sha1.hash
    mov rdi, rbx
    mov rsi, rsp
    mov edx, SHA1_SIZE
    call Memory.xor
    mov eax, SHA1_SIZE
    add rsp, 32
    pop r12
    pop rbx
    ret

method Authentication.sha2
    push rbx
    sub rsp, 32
    mov rbx, rdi
    mov rdi, [password + String.data]
    mov rsi, [password + String.length]
    mov rdx, rbx
    call Sha256.hash
    mov rdi, rbx
    mov esi, SHA256_SIZE
    mov rdx, rsp
    call Sha256.hash
    mov rdi, rsp
    mov esi, SHA256_SIZE
    lea rdx, [stage]
    call Sha256.hash
    movups xmm0, [nonce]
    movups [stage + SHA256_SIZE], xmm0
    mov eax, [nonce + 16]
    mov [stage + SHA256_SIZE + 16], eax
    lea rdi, [stage]
    mov esi, SHA256_SIZE + NONCE_SIZE
    mov rdx, rsp
    call Sha256.hash
    mov rdi, rbx
    mov rsi, rsp
    mov edx, SHA256_SIZE
    call Memory.xor
    mov eax, SHA256_SIZE
    add rsp, 32
    pop rbx
    ret

method Authentication.scramble
    xor eax, eax
    cmp qword [password + String.length], 0
    je .done
    cmp esi, PLUGIN_SHA2
    je Authentication.sha2
    jmp Authentication.native
.done:
    ret

method Authentication.identify
    push rbx
    sub rsp, 16
    mov rbx, rdi
    mov rsi, -1
    xor edx, edx
    call String.index
    mov [rsp + String.data], rbx
    mov [rsp + String.length], rax
    mov rdi, rsp
    lea rsi, [sha2_name]
    call String.equals
    test eax, eax
    jnz .done
    mov rdi, rsp
    lea rsi, [native_name]
    call String.equals
    dec eax
.done:
    add rsp, 16
    pop rbx
    ret

method Authentication.read_greeting
    push rbx
    mov rbx, rdi
    cmp byte [rbx], 10
    jne .invalid
    lea rdi, [rbx + 1]
    mov rsi, [Packet.end]
    sub rsi, rdi
    xor edx, edx
    call String.index
    lea rbx, [rbx + rax + 6]
    lea rax, [rbx + 44]
    cmp rax, [Packet.end]
    ja .invalid
    mov rax, [rbx]
    mov [nonce], rax
    movups xmm0, [rbx + 27]
    mov eax, [rbx + 35]
    movq [nonce + 8], xmm0
    mov [nonce + 16], eax
    lea rdi, [rbx + 40]
    call Authentication.identify
    jmp .done
.invalid:
    mov eax, -1
.done:
    pop rbx
    ret

method Authentication.respond
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 40
    mov r12, rdi
    mov r13, rsi
    mov ebx, edx
    test ebx, ebx
    jns .known
    mov ebx, PLUGIN_SHA2
.known:
    call Packet.resume
    mov edi, CAPABILITIES
    mov esi, 4
    call Packet.integer
    mov edi, 0xffffff
    mov esi, 4
    call Packet.integer
    mov edi, 45
    mov esi, 8
    call Packet.integer
    xor edi, edi
    mov esi, 8
    call Packet.integer
    xor edi, edi
    mov esi, 8
    call Packet.integer
    mov rdi, r12
    call Packet.terminated
    mov rdi, rsp
    mov esi, ebx
    call Authentication.scramble
    mov r14, rax
    mov rdi, r14
    mov esi, 1
    call Packet.integer
    mov rdi, rsp
    mov rsi, r14
    call Packet.bytes
    mov rdi, r13
    call Packet.terminated
    lea rdi, [native_name]
    lea rax, [sha2_name]
    test ebx, ebx
    cmovnz rdi, rax
    call Packet.terminated
    call Packet.send
    add rsp, 40
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

method Authentication.switch
    push rbx
    push r12
    sub rsp, 40
    lea rbx, [rdi + 1]
    mov rdi, rbx
    call Authentication.identify
    test eax, eax
    js .unsupported
    mov r12d, eax
    mov rdi, rbx
    mov rsi, [Packet.end]
    sub rsi, rbx
    xor edx, edx
    call String.index
    lea rbx, [rbx + rax + 1]
    lea rax, [rbx + NONCE_SIZE]
    cmp rax, [Packet.end]
    ja .unsupported
    movups xmm0, [rbx]
    movups [nonce], xmm0
    mov eax, [rbx + 16]
    mov [nonce + 16], eax
    mov rdi, rsp
    mov esi, r12d
    call Authentication.scramble
    mov r12, rax
    call Packet.resume
    mov rdi, rsp
    mov rsi, r12
    call Packet.bytes
    call Packet.send
    jmp .done
.unsupported:
    literal rdi, "the server asks for an unsupported login method"
    call Database.fail
.done:
    add rsp, 40
    pop r12
    pop rbx
    ret

method Authentication.hide_password
    push rbx
    lea rdi, [secret]
    call Buffer.clear
    lea rdi, [secret]
    lea rsi, [password]
    call Buffer.append_string
    lea rdi, [secret]
    literal rsi, 0
    call Buffer.append_string
    mov rdi, [secret + String.data]
    mov rbx, [secret + String.length]
    lea r8, [nonce]
    xor ecx, ecx
.next:
    mov al, [r8 + rcx]
    xor [rdi], al
    inc rdi
    inc ecx
    cmp ecx, NONCE_SIZE
    jb .advance
    xor ecx, ecx
.advance:
    dec rbx
    jnz .next
    pop rbx
    ret

method Authentication.send_secret
    push rbx
    sub rsp, RsaKey_size + String_size
    call Packet.resume
    mov edi, REQUEST_KEY
    mov esi, 1
    call Packet.integer
    call Packet.send
    call Packet.receive
    test rax, rax
    jz .failed
    cmp byte [rax], MORE_DATA
    jne .failed
    inc rax
    mov [rsp + RsaKey_size + String.data], rax
    mov rcx, [Packet.end]
    sub rcx, rax
    mov [rsp + RsaKey_size + String.length], rcx
    mov rdi, rsp
    lea rsi, [rsp + RsaKey_size]
    call RsaKey.parse
    test eax, eax
    jz .failed
    call Authentication.hide_password
    lea rdi, [padded]
    mov rsi, [rsp + RsaKey.length]
    lea rdx, [secret]
    call Oaep.pad
    test eax, eax
    jz .failed
    mov rdi, rsp
    lea rsi, [padded]
    lea rdx, [encrypted]
    call Rsa.power
    test eax, eax
    jz .failed
    call Packet.resume
    lea rdi, [encrypted]
    mov rsi, [rsp + RsaKey.length]
    call Packet.bytes
    call Packet.send
    jmp .done
.failed:
    literal rdi, "the password could not be encrypted for the server"
    call Database.fail
.done:
    add rsp, RsaKey_size + String_size
    pop rbx
    ret

method Authentication.run
    push rbx
    push r12
    push r13
    mov r12, rdi
    mov r13, rsi
    assign password, rdx
    call Packet.receive
    test rax, rax
    jz .lost
    cmp byte [rax], 0xff
    je .refused
    mov rdi, rax
    call Authentication.read_greeting
    mov rdi, r12
    mov rsi, r13
    mov edx, eax
    call Authentication.respond
.next:
    call Packet.receive
    test rax, rax
    jz .lost
    movzx ecx, byte [rax]
    test ecx, ecx
    jz .accepted
    cmp ecx, SWITCH
    je .switch
    cmp ecx, MORE_DATA
    jne .refused
    cmp byte [rax + 1], FAST_ACCEPTED
    je .next
    cmp byte [rax + 1], FULL_REQUIRED
    jne .refused
    call Authentication.send_secret
    jmp .check
.switch:
    mov rdi, rax
    call Authentication.switch
.check:
    test eax, eax
    jnz .next
    jmp .done
.accepted:
    mov eax, 1
    jmp .done
.refused:
    mov rdi, rax
    call Database.report
    jmp .done
.lost:
    literal rdi, "the server closed the connection"
    call Database.fail
.done:
    pop r13
    pop r12
    pop rbx
    ret
