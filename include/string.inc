struc String
    .data resq 1
    .length resq 1
endstruc

%macro string 2+
[section .rodata]
%%text: db %2
%%end: db 0
align 8, db 0
%1: dq %%text, %%end - %%text
__SECT__
%endmacro

%macro assign 2
    movups xmm0, [%2]
    movups [%1], xmm0
%endmacro

%macro literal 2+
    string %%value, %2
    lea %1, [%%value]
%endmacro

extern Memory.equals
extern String.equals
extern String.index
extern String.starts_with
extern String.parse_number
extern Url.decode
extern Date.append
extern Url.hex_digit
extern Url.encode
extern Hex.encode
extern Base64.decode
