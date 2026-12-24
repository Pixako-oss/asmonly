%define SYS.read 0
%define SYS.write 1
%define SYS.close 3
%define SYS.open 2
%define SYS.rt_sigaction 13
%define SYS.dup2 33
%define SYS.alarm 37
%define SYS.socket 41
%define SYS.connect 42
%define SYS.sendto 44
%define SYS.shutdown 48
%define SYS.bind 49
%define SYS.listen 50
%define SYS.setsockopt 54
%define SYS.fork 57
%define SYS.execve 59
%define SYS.exit 60
%define SYS.wait4 61
%define SYS.time 201
%define SYS.accept4 288
%define SYS.pipe2 293
%define SYS.getrandom 318

%define AF_INET 2
%define SOCK_STREAM 1
%define SOCK_DGRAM 2
%define SOCK_CLOEXEC 0x80000
%define O_CLOEXEC 0x80000
%define SOL_SOCKET 1
%define SO_REUSEADDR 2
%define IPPROTO_TCP 6
%define TCP_NODELAY 1
%define MSG_MORE 0x8000
%define SO_RCVTIMEO 20
%define SO_SNDTIMEO 21
%define SHUT_WR 1
%define SIGCHLD 17
%define SIG_DFL 0
%define WNOHANG 1
%define STDIN 0
%define STDOUT 1

%macro system 1
    mov eax, SYS.%1
    syscall
%endmacro
