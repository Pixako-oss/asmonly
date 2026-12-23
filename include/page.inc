struc PageTable
    .base resb HandlerTable_size
    .head resq 1
    .header resq 1
    .body resq 1
    .footer resq 1
endstruc

struc Page
    .base resb Handler_size
    .status resq 1
    .title resq 1
endstruc

%macro page 4+
string %%title, %4
[section .data]
align 8, db 0
%1: dq %2, %3, %%title
__SECT__
%endmacro

extern Page.handle
extern Page.empty
