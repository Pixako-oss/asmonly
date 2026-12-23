struc Route
    .next resq 1
    .path resq 1
    .handler resq 1
endstruc

struc Router
    .routes resq 1
    .fallback resq 1
endstruc

%macro router 2
[section .data]
align 8, db 0
%1: dq 0, %2
__SECT__
%endmacro

%macro route 3
string %%path, %2
[section .data]
align 8, db 0
%%route: dq 0, %%path, %3
__SECT__
    lea rdi, [%1]
    lea rsi, [%%route]
    call Router.add
%endmacro

extern Router.add
extern Router.dispatch
