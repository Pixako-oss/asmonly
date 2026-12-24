%define LOOPBACK 0x0100007f
%define ANY_ADDRESS 0
%define BACKLOG 128
%define CONNECTION_SECONDS 30
%define IDLE_SECONDS 15
%define FINISH_SECONDS 5
%define CONNECTION_LIMIT 512
%define ADDRESS_LIMIT 64

struc Server
    .router resq 1
    .address resq 1
    .port resq 1
endstruc

%macro server 3
[section .data]
align 8, db 0
%1: dq %2, %3, 0
__SECT__
%endmacro

extern Server.run
extern Visitors.add
extern Visitors.collect
extern Visitors.is_allowed
extern Connection.serve
