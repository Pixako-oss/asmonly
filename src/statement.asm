%include "asmonly.inc"

%define COMMAND_PREPARE 0x16
%define COMMAND_EXECUTE 0x17
%define COMMAND_CLOSE 0x19
%define END_OF_ROWS 0xfe

struc Binding
    .type resq 1
    .value resq 1
endstruc

section .bss

identifier: resq 1
column_count: resq 1
binding_count: resq 1
Statement.inserted: resq 1
bindings: resb Binding_size * COLUMN_CAPACITY
column_types: resb COLUMN_CAPACITY

section .text

method Statement.receive
    call Packet.receive
    test rax, rax
    jz .lost
    cmp byte [rax], 0xff
    jne .done
    mov rdi, rax
    jmp Database.report
.lost:
    literal rdi, "the connection was lost"
    jmp Database.fail
.done:
    ret

method Statement.skip_definitions
    push rbx
    lea rbx, [rdi + 1]
    test rdi, rdi
    jz .complete
.next:
    call Statement.receive
    test rax, rax
    jz .done
    dec rbx
    jnz .next
.complete:
    mov eax, 1
.done:
    pop rbx
    ret

method Statement.definition_type
    push rbx
    mov ebx, 6
.next:
    call Packet.read_length
    lea rdi, [rdx + rax]
    dec ebx
    jnz .next
    movzx eax, byte [rdi + 7]
    pop rbx
    ret

method Statement.read_columns
    push rbx
    xor ebx, ebx
.next:
    call Statement.receive
    test rax, rax
    jz .done
    mov rdi, rax
    call Statement.definition_type
    lea rcx, [column_types]
    mov [rcx + rbx], al
    inc rbx
    cmp rbx, [column_count]
    jb .next
    call Statement.receive
.done:
    pop rbx
    ret

method Statement.prepare
    push rbx
    mov rbx, rdi
    call Database.connect
    test eax, eax
    jz .done
    mov qword [binding_count], 0
    call Packet.begin
    mov edi, COMMAND_PREPARE
    mov esi, 1
    call Packet.integer
    mov rdi, [rbx + String.data]
    mov rsi, [rbx + String.length]
    call Packet.bytes
    call Packet.send
    test eax, eax
    jz .done
    call Statement.receive
    test rax, rax
    jz .done
    mov ecx, [rax + 1]
    mov [identifier], rcx
    movzx ebx, word [rax + 5]
    movzx edi, word [rax + 7]
    call Statement.skip_definitions
    test rax, rax
    jz .done
    mov rdi, rbx
    call Statement.skip_definitions
.done:
    pop rbx
    ret

method Statement.bind
    mov rax, [binding_count]
    cmp rax, COLUMN_CAPACITY
    jae .done
    inc qword [binding_count]
    shl rax, 4
    lea rcx, [bindings]
    mov [rcx + rax + Binding.type], rdi
    mov [rcx + rax + Binding.value], rsi
.done:
    ret

method Statement.write_types
    push rbx
    push r12
    lea rbx, [bindings]
    mov r12, [binding_count]
.next:
    mov rdi, [rbx + Binding.type]
    mov esi, 2
    call Packet.integer
    add rbx, Binding_size
    dec r12
    jnz .next
    pop r12
    pop rbx
    ret

method Statement.write_values
    push rbx
    push r12
    lea rbx, [bindings]
    mov r12, [binding_count]
.next:
    mov rdi, [rbx + Binding.value]
    cmp qword [rbx + Binding.type], TYPE_INTEGER
    je .integer
    call Packet.text
    jmp .advance
.integer:
    mov rdi, [rdi]
    mov esi, 8
    call Packet.integer
.advance:
    add rbx, Binding_size
    dec r12
    jnz .next
    pop r12
    pop rbx
    ret

method Statement.write_command
    call Packet.begin
    mov edi, COMMAND_EXECUTE
    mov esi, 1
    call Packet.integer
    mov rdi, [identifier]
    mov esi, 5
    call Packet.integer
    mov edi, 1
    mov esi, 4
    call Packet.integer
    mov rsi, [binding_count]
    test rsi, rsi
    jz .done
    add rsi, 7
    shr rsi, 3
    xor edi, edi
    call Packet.integer
    mov edi, 1
    mov esi, 1
    call Packet.integer
    call Statement.write_types
    call Statement.write_values
.done:
    ret

method Statement.execute
    call Statement.write_command
    call Packet.send
    test eax, eax
    jz .done
    call Statement.receive
    test rax, rax
    jz .done
    mov rdi, rax
    call Packet.read_length
    mov [column_count], rax
    test rax, rax
    jz .changed
    cmp rax, COLUMN_CAPACITY
    ja .too_many
    call Statement.read_columns
    test rax, rax
    setnz al
    movzx eax, al
    jmp .done
.changed:
    mov rdi, rdx
    call Packet.read_length
    mov rdi, rdx
    call Packet.read_length
    mov [Statement.inserted], rax
    mov eax, 1
    jmp .done
.too_many:
    literal rdi, "the result has too many columns"
    call Database.fail
.done:
    ret

method Statement.read_text
    push rbx
    push r12
    mov rbx, rsi
    call Packet.read_length
    mov r12, rdx
    mov rcx, [Packet.end]
    sub rcx, rdx
    cmp rax, rcx
    ja .invalid
    mov [rbx + String.length], rax
    add r12, rax
    mov rdi, rdx
    mov rsi, rax
    call Arena.store
    test rax, rax
    jz .invalid
    mov [rbx + String.data], rax
    mov rax, r12
    jmp .done
.invalid:
    xor eax, eax
.done:
    pop r12
    pop rbx
    ret

method Statement.read_value
    cmp dl, 1
    je .tiny
    cmp dl, 2
    je .short
    cmp dl, 3
    je .long
    cmp dl, 9
    je .long
    cmp dl, TYPE_INTEGER
    jne Statement.read_text
    mov rcx, [rdi]
    lea rax, [rdi + 8]
    jmp .store
.tiny:
    movsx rcx, byte [rdi]
    lea rax, [rdi + 1]
    jmp .store
.short:
    movsx rcx, word [rdi]
    lea rax, [rdi + 2]
    jmp .store
.long:
    movsxd rcx, dword [rdi]
    lea rax, [rdi + 4]
.store:
    mov [rsi], rcx
    ret

method Statement.read_row
    push rbx
    push r12
    push r13
    push r14
    mov r12, rsi
    lea r13, [rdi + 1]
    mov rdi, [column_count]
    add rdi, 9
    shr rdi, 3
    add rdi, r13
    xor ebx, ebx
.next:
    cmp rdi, [Packet.end]
    ja .invalid
    lea ecx, [rbx + 2]
    mov r14d, ecx
    shr r14d, 3
    movzx eax, byte [r13 + r14]
    and ecx, 7
    bt eax, ecx
    jc .null
    mov rsi, r12
    lea rcx, [column_types]
    mov dl, [rcx + rbx]
    call Statement.read_value
    test rax, rax
    jz .invalid
    mov rdi, rax
    jmp .advance
.null:
    mov qword [r12], 0
    mov qword [r12 + 8], 0
.advance:
    add r12, VALUE_SIZE
    inc rbx
    cmp rbx, [column_count]
    jb .next
    mov eax, 1
    jmp .done
.invalid:
    literal rdi, "a row could not be read"
    call Database.fail
    dec eax
.done:
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

method Statement.fetch
    push rbx
    mov rbx, rdi
    call Statement.receive
    test rax, rax
    jz .failed
    cmp byte [rax], END_OF_ROWS
    je .end
    mov rdi, rax
    mov rsi, rbx
    call Statement.read_row
    jmp .done
.failed:
    mov eax, -1
    jmp .done
.end:
    xor eax, eax
.done:
    pop rbx
    ret

method Statement.finish
    call Statement.receive
    test rax, rax
    jz .done
    cmp byte [rax], END_OF_ROWS
    sete al
    movzx eax, al
.done:
    ret

method Statement.close
    cmp qword [Database.socket], 0
    jl .done
    call Packet.begin
    mov edi, COMMAND_CLOSE
    mov esi, 1
    call Packet.integer
    mov rdi, [identifier]
    mov esi, 4
    call Packet.integer
    call Packet.send
.done:
    ret
