struc SocketAddress
    .family resw 1
    .port resw 1
    .address resd 1
    .padding resq 1
endstruc

extern Address.parse
extern Address.is_private
extern Resolver.resolve
extern Socket.listen
extern Socket.connect
extern Socket.hold
extern Socket.write_all
extern Socket.read_all
extern Socket.finish
