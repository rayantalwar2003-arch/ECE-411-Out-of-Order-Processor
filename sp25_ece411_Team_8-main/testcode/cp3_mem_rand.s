.section .text
.globl  _start
_start:
        lui     x6,  0xAAAAB           # x6 = 0xAAAA_B000
        addi    x6,  x6, 0x000

        lui     x1,  0x12345           ; addi x1, x1, 0x678
        addi    x1,  x1, 0x678

        lui     x2,  0x0BAD0           ; xor  x2, x2, x1
        xor     x2,  x2, x1

        lui     x3,  0x05555           ; ori  x3, x3, 0x0AA
        ori     x3,  x3, 0x0AA

        lui     x4,  0x0C0DE           ; andi x4, x4, 0x5FF
        andi    x4,  x4, 0x5FF

        lui     x5,  0x00001           ; add  x5, x4, x3
        add     x5,  x4,  x3
        add     x7, x6, x3
        andi    x8, x7, 0x3FF

# ──────────────────────────────────────────────────────────────────────────────
# 2.  Inter‑mixed ALU + memory ops with tight dependencies
# ──────────────────────────────────────────────────────────────────────────────
        sw      x1,     0(x6)          # [B000] ← x1
        addi    x1,   x1,  1           # x1 ← x1 + 1
        lw      x7,     0(x6)          # x7 = old x1  (RAW)

        slli    x7,   x7,  2           # x7 <<= 2
        sw      x7,     4(x6)          # [B004] ← x7   (aligned word)

        add     x8,   x7,  x2          # x8 = (x7)+x2
        sh      x8,     8(x6)          # [B008] ← half‑word (aligned)

        srli    x8,   x8,  4           # x8 >>= 4
        sb      x8,    10(x6)          # [B00A] ← byte

        lh      x9,     8(x6)          # x9  = half just stored
        addi    x9,   x9, -5           # x9  -= 5
        sw      x9,    12(x6)          # [B00C] ← word

        lw      x10,   12(x6)          # x10 = word just written
        xor     x10, x10, x3           # x10 ^= x3
        sh      x10,   16(x6)          # [B010] ← half

        lhu     x11,   16(x6)          # x11 = unsigned half
        add     x11, x11, x4           # x11 += x4
        sb      x11,   18(x6)          # [B012] byte (unaligned ok)

        lb      x12,   18(x6)          # x12 = signed byte
        srai    x12, x12, 2            # arithmetic >>2
        sw      x12,   20(x6)          # [B014] word

        lw      x13,   20(x6)          # x13 = word
        slti    x14, x13, 1000         # x14 = (x13<1000)?1:0
        add     x15, x14, x5           # x15 = x14 + x5
        sh      x15,   24(x6)          # [B018] half

        lhu     x16,   24(x6)          # x16 = unsigned half
        sltiu   x17, x16, 500          # unsigned compare
        and     x18, x17, x2           # x18 = x17 & x2
        sb      x18,   26(x6)          # [B01A] byte

        lbu     x19,   26(x6)          # x19 = zero‑ext byte
        or      x20, x19, x3           # x20 = x19 | x3
        sw      x20,   28(x6)          # [B01C] word

        addi    x21, x20,  7           # x21 = x20+7
        sll     x22, x21,  1           # x22 = x21<<1
        srli    x23, x22, 3            # x23 = logical >>3
        srai    x24, x23, 1            # x24 = arith >>1
        xor     x25, x24, x1           # x25 = x24^x1
        andi    x26, x25, 0x0F0        # mask
        ori     x27, x26, 0x00A        # set bits

        sh      x27,   32(x6)          # [B020] half (new address)
        lhu     x28,   32(x6)          # x28 = verify write
        add     x29, x28, x27          # use both
        sw      x29,   36(x6)

# ──────────────────────────────────────────────────────────────────────────────
# 3.  Sentinel & padding
# ──────────────────────────────────────────────────────────────────────────────
        slti    x0,  x0,  -256         # magic halt
        nop
        nop
        nop
        nop
        nop
        nop
        nop
        nop