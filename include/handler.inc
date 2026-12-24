struc HandlerTable
    .handle resq 1
    .stateless resq 1
endstruc

%macro action 1
extern %1
[section .rodata]
align 8, db 0
%%table: dq %1.handle, 0
%1: dq %%table
__SECT__
%endmacro

struc Handler
    .base resb Object_size
endstruc
