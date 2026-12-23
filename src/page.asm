%include "asmonly.inc"

section .text

%macro section_of_page 1
    mov rdi, self
    mov rsi, req
    mov rdx, res
    invoke %1
%endmacro

view Page.handle
    mov rax, [self + Page.status]
    mov [res + Response.status], rax
    lea rax, [ContentType.html]
    mov [res + Response.type], rax
    raw '<!doctype html><html lang="en"><head><meta charset="utf-8">'
    raw '<meta name="viewport" content="width=device-width, initial-scale=1">'
    open "title"
    output [self + Page.title]
    close "title"
    section_of_page PageTable.head
    raw "</head><body>"
    section_of_page PageTable.header
    section_of_page PageTable.body
    section_of_page PageTable.footer
    raw "</body></html>"
endview

method Page.empty
    ret
