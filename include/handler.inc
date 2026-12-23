struc HandlerTable
    .handle resq 1
endstruc

struc Handler
    .base resb Object_size
endstruc
