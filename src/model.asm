%include "asmonly.inc"

buffer statement, 4096

section .text

method Model.migrate
    mov rdi, [rdi + Model.create_query]
    call Statement.prepare
    test eax, eax
    jz .done
    call Statement.execute
    push rax
    call Statement.close
    pop rax
.done:
    ret

method Model.build_select
    push rbx
    push r12
    mov rbx, rdi
    mov r12, rsi
    lea rdi, [statement]
    call Buffer.clear
    lea rdi, [statement]
    mov rsi, [rbx + Model.select_query]
    call Buffer.append_string
    lea rdi, [statement]
    literal rsi, "`"
    call Buffer.append_string
    lea rdi, [statement]
    mov rsi, [r12 + Column.name]
    call Buffer.append_string
    lea rdi, [statement]
    literal rsi, "`=? ORDER BY `id` DESC LIMIT 1"
    call Buffer.append_string
    pop r12
    pop rbx
    ret

method Model.fetch
    push rbx
    push r12
    mov rbx, rdi
    call Statement.execute
    test eax, eax
    jz .failed
    lea rdi, [rbx + Record.id]
    call Statement.fetch
    mov r12d, eax
    test eax, eax
    jle .close
    mov rdi, rsp
    call Statement.fetch
    test eax, eax
    jnz .failed
.close:
    call Statement.close
    mov eax, r12d
    jmp .done
.failed:
    mov eax, -1
.done:
    pop r12
    pop rbx
    ret

method Model.find_by
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov r13, rdx
    mov rax, [rbx + Record.model]
    mov r12, [rax + Model.columns]
    lea r12, [r12 + rsi - Record.id]
    mov rdi, rax
    mov rsi, r12
    call Model.build_select
    lea rdi, [statement]
    call Statement.prepare
    test rax, rax
    jz .failed
    mov rdi, [r12 + Column.type]
    mov rsi, r13
    call Statement.bind
    mov rdi, rbx
    call Model.fetch
    jmp .done
.failed:
    mov eax, -1
.done:
    pop r13
    pop r12
    pop rbx
    ret

method Model.find
    sub rsp, 24
    mov [rsp], rsi
    mov rdx, rsp
    mov esi, Record.id
    call Model.find_by
    add rsp, 24
    ret

method Model.bind_fields
    push rbx
    push r12
    push r13
    mov rax, [rdi + Record.model]
    lea rbx, [rdi + Record.fields]
    mov r12, [rax + Model.columns]
    add r12, Column_size
    mov r13, [rax + Model.count]
.next:
    mov rdi, [r12 + Column.type]
    mov rsi, rbx
    call Statement.bind
    add rbx, VALUE_SIZE
    add r12, Column_size
    dec r13
    jnz .next
    pop r13
    pop r12
    pop rbx
    ret

method Model.bind_identifier
    lea rsi, [rdi + Record.id]
    mov edi, TYPE_INTEGER
    jmp Statement.bind

method Model.finish
    call Statement.execute
    test eax, eax
    jz .done
    call Statement.close
    mov eax, 1
.done:
    ret

method Model.save
    push rbx
    mov rbx, rdi
    cmp qword [rbx + Record.id], 0
    jne .update
    mov rax, [rbx + Record.model]
    mov rdi, [rax + Model.insert_query]
    call Statement.prepare
    test rax, rax
    jz .failed
    mov rdi, rbx
    call Model.bind_fields
    call Model.finish
    test eax, eax
    jz .done
    mov rcx, [Statement.inserted]
    mov [rbx + Record.id], rcx
    jmp .done
.update:
    mov rax, [rbx + Record.model]
    mov rdi, [rax + Model.update_query]
    call Statement.prepare
    test rax, rax
    jz .failed
    mov rdi, rbx
    call Model.bind_fields
    mov rdi, rbx
    call Model.bind_identifier
    call Model.finish
    jmp .done
.failed:
    xor eax, eax
.done:
    pop rbx
    ret

method Model.delete
    push rbx
    mov rbx, rdi
    mov rax, [rbx + Record.model]
    mov rdi, [rax + Model.delete_query]
    call Statement.prepare
    test rax, rax
    jz .failed
    mov rdi, rbx
    call Model.bind_identifier
    call Model.finish
    test eax, eax
    jz .done
    mov qword [rbx + Record.id], 0
    jmp .done
.failed:
    xor eax, eax
.done:
    pop rbx
    ret

method Model.list
    push rbx
    push r12
    sub rsp, 40
    mov rbx, rdi
    mov [rsp], rsi
    mov [rsp + VALUE_SIZE], rdx
    lea rdi, [statement]
    call Buffer.clear
    mov rax, [rbx + Record.model]
    lea rdi, [statement]
    mov rsi, [rax + Model.select_query]
    call Buffer.append_string
    lea rdi, [statement]
    literal rsi, "`id`<? ORDER BY `id` DESC LIMIT ?"
    call Buffer.append_string
    lea rdi, [statement]
    call Statement.prepare
    test rax, rax
    jz .failed
    mov edi, TYPE_INTEGER
    mov rsi, rsp
    call Statement.bind
    mov edi, TYPE_INTEGER
    lea rsi, [rsp + VALUE_SIZE]
    call Statement.bind
    call Statement.execute
    jmp .done
.failed:
    xor eax, eax
.done:
    add rsp, 40
    pop r12
    pop rbx
    ret

method Model.next
    push rbx
    lea rdi, [rdi + Record.id]
    call Statement.fetch
    mov ebx, eax
    test eax, eax
    jnz .done
    call Statement.close
.done:
    mov eax, ebx
    pop rbx
    ret
