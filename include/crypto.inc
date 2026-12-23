%define SHA1_SIZE 20
%define SHA256_SIZE 32

struc RsaKey
    .modulus resq 1
    .length resq 1
    .exponent resq 1
endstruc

extern Digest.run
extern Sha1.hash
extern Sha256.hash
extern Random.fill
extern Rsa.power
extern RsaKey.parse
extern Oaep.pad
extern Memory.xor
