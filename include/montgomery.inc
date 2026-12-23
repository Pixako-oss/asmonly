%define LIMB_CAPACITY 64

struc Montgomery
    .limbs resq 1
    .inverse resq 1
    .modulus resq LIMB_CAPACITY
    .square resq LIMB_CAPACITY
    .base resq LIMB_CAPACITY
    .result resq LIMB_CAPACITY
    .one resq LIMB_CAPACITY
    .product resq LIMB_CAPACITY * 2 + 2
endstruc

extern Montgomery.prepare
extern Montgomery.multiply
