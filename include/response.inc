struc Response
    .status resq 1
    .type resq 1
    .body resq 1
endstruc

extern ContentType.html
extern ContentType.css
extern ContentType.plain
extern Response.write
extern Response.write_escaped
extern Response.fail
extern Response.send
