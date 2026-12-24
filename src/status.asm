%include "asmonly.inc"

%macro status 2
string %1, %2
%endmacro

status Status.ok, "200 OK"
status Status.found, "302 Found"
status Status.see_other, "303 See Other"
status Status.bad_request, "400 Bad Request"
status Status.forbidden, "403 Forbidden"
status Status.not_found, "404 Not Found"
status Status.method_not_allowed, "405 Method Not Allowed"
status Status.headers_too_large, "431 Request Header Fields Too Large"
status Status.server_error, "500 Internal Server Error"
