# Immediate edge cases: 16-bit limits, sign- vs zero-extension
        addi  $s0,$zero,32767   # 00007fff
        addi  $s1,$zero,-32768  # ffff8000 (sign-extend)
        ori   $s2,$zero,0xFFFF  # 0000ffff (zero-extend)
        lui   $s3,0xFFFF        # ffff0000
        nop 3
        sltiu $s4,$s2,-1        # 1  (imm -> ffffffff, unsigned)
        slti  $s5,$s1,-1        # 1  (signed)
        addiu $s6,$s1,-1        # ffff7fff
        xori  $s7,$s3,0x8000    # ffff8000
        halt
