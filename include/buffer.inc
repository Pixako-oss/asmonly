struc Buffer
    .base resb String_size
    .capacity resq 1
    .overflow resq 1
endstruc

%macro buffer 2
[section .bss]
%%storage: resb %2
[section .data]
align 8, db 0
%1: dq %%storage, 0, %2, 0
__SECT__
%endmacro

extern Buffer.append
extern Buffer.append_string
extern Buffer.append_escaped
extern Buffer.append_number
extern Buffer.clear
