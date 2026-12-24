%include "asmonly.inc"

%define DEFAULT_PORT 3306
%define ERROR_TEXT 9

string host_name, "DATABASE_HOST"
string port_name, "DATABASE_PORT"
string database_name, "DATABASE_NAME"
string user_name, "DATABASE_USER"
string password_name, "DATABASE_PASSWORD"

section .data

align 8, db 0
Database.socket: dq -1

section .bss

host: resb String_size
port: resb String_size
name: resb String_size
user: resb String_size
password: resb String_size
address: resq 1

section .text

method Database.fail
    push rbx
    mov rbx, rdi
    print "database: "
    mov rdi, rbx
    call Console.print
    print 10
    call Database.close
    xor eax, eax
    pop rbx
    ret

method Database.report
    sub rsp, 24
    mov rcx, [Packet.end]
    lea rax, [rdi + ERROR_TEXT]
    sub rcx, rax
    ja .print
    literal rdi, "unexpected answer from the server"
    jmp .fail
.print:
    mov [rsp + String.data], rax
    mov [rsp + String.length], rcx
    mov rdi, rsp
.fail:
    call Database.fail
    add rsp, 24
    ret

%macro setting 2
    lea rdi, [%1]
    lea rsi, [%2]
    call Env.get
%endmacro

method Database.is_configured
    setting host_name, host
    test eax, eax
    jz .done
    setting database_name, name
    test eax, eax
    jz .done
    setting user_name, user
.done:
    ret

method Database.open_socket
    setting password_name, password
    setting port_name, port
    test eax, eax
    jz .default
    lea rdi, [port]
    call String.parse_number
    jmp .resolve
.default:
    mov eax, DEFAULT_PORT
.resolve:
    push rax
    lea rdi, [host]
    lea rsi, [address]
    call Resolver.resolve
    pop rsi
    test eax, eax
    jz .failed
    mov edi, [address]
    mov edx, SOCK_STREAM
    jmp Socket.connect
.failed:
    mov rax, -1
    ret

method Database.connect
    mov eax, 1
    cmp qword [Database.socket], 0
    jge .done
    call Database.is_configured
    test eax, eax
    jz .missing
    call Database.open_socket
    test rax, rax
    js .unreachable
    mov [Database.socket], rax
    lea rdi, [user]
    lea rsi, [name]
    lea rdx, [password]
    jmp Authentication.run
.missing:
    literal rdi, "DATABASE_HOST, DATABASE_NAME and DATABASE_USER are not all set"
    jmp Database.fail
.unreachable:
    literal rdi, "could not reach the server"
    jmp Database.fail
.done:
    ret

method Database.lock
    push rbx
    sub rsp, VALUE_SIZE
    mov rbx, rdi
    literal rdi, "SELECT GET_LOCK(?,5)"
    call Statement.prepare
    test rax, rax
    jz .done
    mov edi, TYPE_TEXT
    mov rsi, rbx
    call Statement.bind
    call Statement.execute
    test eax, eax
    jz .done
    mov rdi, rsp
    call Statement.fetch
    cmp eax, 1
    mov eax, 0
    jne .done
    call Statement.finish
    test eax, eax
    jz .done
    call Statement.close
    xor eax, eax
    cmp qword [rsp], 1
    sete al
.done:
    add rsp, VALUE_SIZE
    pop rbx
    ret

method Database.close
    mov rdi, [Database.socket]
    test rdi, rdi
    js .done
    system close
    mov qword [Database.socket], -1
    jmp Packet.reset
.done:
    ret
