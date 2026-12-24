%include "asmonly.inc"

section .rodata

align 8, db 0
Asset.table:
istruc HandlerTable
    at HandlerTable.handle, dq Asset.handle
    at HandlerTable.stateless, dq 1
iend

section .data

align 8, db 0
served:
istruc Buffer
iend

section .text

method Asset.handle
    mov rax, [rdi + Asset.type]
    mov [rdx + Response.type], rax
    assign served, rdi + Asset.content
    lea rax, [served]
    mov [rdx + Response.body], rax
    ret
