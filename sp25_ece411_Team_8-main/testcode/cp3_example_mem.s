.section .text
.globl _start
_start:

    lui x6, 0xaaaab
    addi x6, x6, 0x000
    lui x5, 0x12345
    addi x5, x5, 0x678
    lui x7, 0x00001
    addi x7, x7, 0x234
    lui x9, 0x00000
    addi x9, x9, 0x0AB
    lui x11, 0x87654
    addi x11, x11, 0x321
    lui x13, 0x00005
    addi x13, x13, 0x678
    lui x15, 0x00000
    addi x15, x15, 0x0CD
    lui x17, 0x89ABC
    addi x17, x17, 0x5EF
    lui x19, 0x00009
    addi x19, x19, 0x5BC
    lui x21, 0x00000
    addi x21, x21, 0x0EF
    lui x23, 0xDEADB
    addi x23, x23, 0x5EF
    lui x25, 0x0000D
    addi x25, x25, 0x5AD
    lui x27, 0x00000
    addi x27, x27, 0x0FF

    sw      x5,     0(x6)          # [B000] ← x1
    addi    x5,   x5,  1           # x1 ← x1 + 1
    lw      x7,     0(x6)          # x7 = old x1  (RAW)
    
    sw x5, 0(x6) 
    lw x5, 0(x6)

    sh x7, 4(x6)
    lh x7, 4(x6)

    sb x9, 6(x6) 
    sw x11, 8(x6) 
    sh x13, 12(x6)
    sb x15, 14(x6)
    sw x17, 16(x6)
    sh x19, 20(x6)
    sb x21, 22(x6)
    sw x23, 24(x6) 
    sh x25, 28(x6)
    sb x27, 30(x6)
    
    # Load values from the same memory locations
    lw x5, 0(x6)
    lh x7, 4(x6)
    lhu x8, 4(x6)
    lb x9, 6(x6)
    lbu x10, 6(x6)
    lw x11, 8(x6) 
    lh x13, 12(x6)
    lhu x14, 12(x6)
    lb x15, 14(x6)
    lbu x16, 14(x6)
    lw x17, 16(x6)
    lh x19, 20(x6)
    lhu x20, 20(x6)
    lb x21, 22(x6)
    lbu x22, 22(x6)
    lw x23, 24(x6) 
    lh x25, 28(x6)
    lhu x26, 28(x6)
    lb x27, 30(x6) 
    lbu x28, 30(x6) # Load unsigned byte
    
    slti x0, x0, -256 # this is the magic instruction to end the simulation
    nop               # preventing fetching illegal instructions
    nop
    nop
    nop
    nop