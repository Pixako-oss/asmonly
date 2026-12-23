struc String
    .data resq 1
    .length resq 1
endstruc

%macro string 2+
[section .rodata]
%%text: db %2
%%end:
align 8, db 0
%1: dq %%text, %%end - %%text
__SECT__
%endmacro

%macro literal 2+
    string %%value, %2
    lea %1, [%%value]
%endmacro

extern Memory.equals
extern String.equals
extern String.index
extern Url.decode
