%define REQUEST_CAPACITY 8192

struc Request
    .method resb String_size
    .path resb String_size
    .query resb String_size
    .length resq 1
    .data resb REQUEST_CAPACITY
endstruc

extern Request.receive
extern Request.parameter
extern Request.header
extern Request.cookie
extern Request.is_head
extern Request.is_readable
