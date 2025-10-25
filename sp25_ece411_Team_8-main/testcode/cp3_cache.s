.section .text
.globl _start
_start:

    # Base pointer at 0xAAAAB000
    lui   x1, 0xAAAAB
    addi  x1, x1, 0x000

    # Register setup with data dependencies
    lui   x2, 0x12345
    addi  x2, x2, 0x678
    lui   x3, 0x23456
    auipc x3, 0x10         # test AUIPC
    xor   x4, x2, x3
    addi  x5, x4, 42
    sll   x6, x5, x2
    add   x7, x6, x3
    andi  x8, x7, 0x3FF
    srli  x9, x8, 3

    # Memory writes from 0xAAAAB000 to 0xAAAAB03F (64B+)
    sw    x2,   0(x1)
    sh    x3,   4(x1)
    sb    x4,   6(x1)
    sw    x5,   8(x1)
    sh    x6,  12(x1)
    sb    x7,  14(x1)
    sw    x8,  16(x1)
    sh    x9,  20(x1)
    sb    x2,  22(x1)
    sw    x3,  24(x1)
    sh    x4,  28(x1)
    sb    x5,  30(x1)
    sw    x6,  32(x1)
    sh    x7,  36(x1)
    sb    x8,  38(x1)
    sw    x9,  40(x1)
    sh    x2,  44(x1)
    sb    x3,  46(x1)
    sw    x4,  48(x1)
    sh    x5,  52(x1)
    sb    x6,  54(x1)
    sw    x7,  56(x1)
    sh    x8,  60(x1)
    sb    x9,  62(x1)

    # Memory reads with type mix
    lw    x10,  0(x1)
    lh    x11,  4(x1)
    lbu   x12, 6(x1)
    lw    x13, 8(x1)
    lhu   x14, 12(x1)
    lb    x15, 14(x1)
    lw    x16, 16(x1)
    lh    x17, 20(x1)
    lbu   x18, 22(x1)
    lw    x19, 24(x1)
    lhu   x20, 28(x1)
    lb    x21, 30(x1)
    lw    x22, 32(x1)
    lh    x23, 36(x1)
    lbu   x24, 38(x1)
    lw    x25, 40(x1)
    lhu   x26, 44(x1)
    lb    x27, 46(x1)
    lw    x28, 48(x1)
    lh    x29, 52(x1)
    lbu   x30, 54(x1)
    lw    x31, 56(x1)

    # ALU Chains
    add  x5,  x10, x11
    sub  x6,  x12, x13
    xor  x7,  x14, x15
    or   x8,  x16, x17
    and  x9,  x18, x19
    sll  x10, x20, x21
    srl  x11, x22, x23
    sra  x12, x24, x25
    slti x13, x26, 100
    sltiu x14, x27, 200
    xori x15, x28, 0x5AA
    ori  x16, x29, 0x555
    andi x17, x30, 0x0F0
    addi x18, x31, 1

    # Final writeback burst with new values
    sw    x5,   64(x1)
    sh    x6,   68(x1)
    sb    x7,   70(x1)
    sw    x8,   72(x1)
    sh    x9,   76(x1)
    sb    x10,  78(x1)
    sw    x11,  80(x1)
    sh    x12,  84(x1)
    sb    x13,  86(x1)
    sw    x14,  88(x1)
    sh    x15,  92(x1)
    sb    x16,  94(x1)
    sw    x17,  96(x1)
    sh    x18, 100(x1)

    # Sentinel to end simulation
    slti x0, x0, -256
    nop
    nop
    nop
    nop
    nop
