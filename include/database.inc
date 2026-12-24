%define TYPE_INTEGER 8
%define TYPE_TEXT 0xfd
%define VALUE_SIZE 16
%define COLUMN_CAPACITY 32

extern Database.connect
extern Database.close
extern Database.is_configured
extern Database.fail
extern Database.lock
extern Database.report
extern Database.socket
extern Authentication.run
extern Packet.begin
extern Packet.resume
extern Packet.integer
extern Packet.bytes
extern Packet.text
extern Packet.terminated
extern Packet.send
extern Packet.receive
extern Packet.end
extern Packet.reset
extern Packet.read_length
extern Statement.prepare
extern Statement.bind
extern Statement.execute
extern Statement.fetch
extern Statement.finish
extern Statement.close
extern Statement.inserted
extern Arena.store
