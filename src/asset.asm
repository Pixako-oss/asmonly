%include "asmonly.inc"

section .rodata

align 8, db 0
Asset.table:
istruc HandlerTable
    at HandlerTable.handle, dq Asset.handle
iend

section .text

method Asset.handle
    mov rax, [rdi + Asset.type]
    mov [rdx + Response.type], rax
    lea rsi, [rdi + Asset.content]
    mov rdi, rdx
    jmp Response.write
