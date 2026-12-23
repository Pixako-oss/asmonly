struc Object
    .vtable resq 1
endstruc

%macro method 1
%1:
%endmacro

%macro invoke 1
    mov rax, [rdi + Object.vtable]
    call [rax + %1]
%endmacro
