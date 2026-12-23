%define self rbp
%define req r12
%define res rbx

%macro view 1
method %1
    push rbp
    push r12
    push rbx
    mov self, rdi
    mov req, rsi
    mov res, rdx
%endmacro

%macro endview 0
    pop rbx
    pop r12
    pop rbp
    ret
%endmacro

%macro raw 1+
    literal rsi, %1
    mov rdi, res
    call Response.write
%endmacro

%macro text 1+
    literal rsi, %1
    mov rdi, res
    call Response.write_escaped
%endmacro

%macro output 1
    mov rsi, %1
    mov rdi, res
    call Response.write_escaped
%endmacro

%macro open 1-2
%if %0 == 2
    raw "<", %1, " ", %2, ">"
%else
    raw "<", %1, ">"
%endif
%endmacro

%macro close 1
    raw "</", %1, ">"
%endmacro

%macro element 2-3
%if %0 == 3
    open %1, %3
%else
    open %1
%endif
    text %2
    close %1
%endmacro

%macro render 1
    lea rdi, [%1]
    mov rsi, req
    mov rdx, res
    invoke ComponentTable.render
%endmacro
