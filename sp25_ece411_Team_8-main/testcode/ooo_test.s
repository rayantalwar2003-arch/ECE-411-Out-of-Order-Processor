.align 4
.section .text
.globl _start

_start:
    # Initialize registers
    li x1, 10
    li x2, 20
    li x5, 50
    li x6, 60
    li x8, 21
    li x9, 28
    li x11, 8
    li x12, 4
    li x14, 3
    li x15, 1

    nop
    nop
    nop
    nop
    nop
    nop

    # Long latency op (should take longer to finish)
    mul x3, x1, x2

    # These instructions should resolve early
    add x4, x5, x6
    xor x7, x8, x9
    sll x10, x11, x12
    and x13, x14, x15

    # --- Branch Tests ---

    # BEQ - taken
    beq x1, x1, label1
    add x16, x0, x0   # skipped if branch taken

label1:
    # BNE - taken
    bne x1, x2, label2
    add x17, x0, x0   # skipped

label2:
    # BLT - taken
    blt x1, x2, label3
    add x18, x0, x0   # skipped

label3:
    # BGE - taken
    bge x2, x1, label4
    add x19, x0, x0   # skipped

label4:
    # JAL - jump to label5
    jal x20, label5
    add x21, x0, x0   # skipped

label5:
    li x22, 123

    # JALR - jump to label6
    la x31, label6    # load address of label6 into x31
    jalr x23, x31, 0  # jump to label6

    add x24, x0, x0   # skipped

label6:
    li x25, 222

# Halt with illegal instruction (for simulation stop)
halt:
    slti x0, x0, -256
