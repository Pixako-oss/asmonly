%macro print 1+
    literal rdi, %1
    call Console.print
%endmacro

extern Console.print
extern Arguments.port
