struc Response
    .status resq 1
    .type resq 1
    .body resq 1
    .headers resq 1
    .persistent resq 1
endstruc

extern ContentType.html
extern ContentType.css
extern ContentType.plain
extern Response.write
extern Response.write_escaped
extern Response.header
extern Response.redirect
extern Response.set_cookie
extern Response.clear_cookie
extern Cookie.secure
extern Response.fail
extern Response.send
