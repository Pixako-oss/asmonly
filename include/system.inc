%define SYS.read 0
%define SYS.write 1
%define SYS.close 3
%define SYS.rt_sigaction 13
%define SYS.alarm 37
%define SYS.socket 41
%define SYS.accept 43
%define SYS.shutdown 48
%define SYS.bind 49
%define SYS.listen 50
%define SYS.setsockopt 54
%define SYS.fork 57
%define SYS.exit 60

%define AF_INET 2
%define SOCK_STREAM 1
%define SOL_SOCKET 1
%define SO_REUSEADDR 2
%define SHUT_WR 1
%define SIGCHLD 17
%define SIG_IGN 1
%define STDOUT 1

%macro system 1
    mov eax, SYS.%1
    syscall
%endmacro
