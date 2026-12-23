struc Asset
    .base resb Handler_size
    .type resq 1
    .content resb String_size
endstruc

%macro asset 2
section .rodata
align 8, db 0
%1: dq Asset.table, %2, %%content, %1.end - %%content
%%content:
%endmacro

%macro endasset 1
%1.end:
%endmacro

%macro rule 2
    db %1, "{", %2, "}"
%endmacro

%macro media 1
    db "@media ", %1, "{"
%endmacro

%macro endmedia 0
    db "}"
%endmacro

extern Asset.table
extern Asset.handle
