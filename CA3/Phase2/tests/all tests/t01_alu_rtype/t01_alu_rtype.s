# ALU R-type: every R-type ALU op on $t0=7, $t1=-3
        addi $t0,$zero,7
        addi $t1,$zero,-3
        nop 3
        add  $s0,$t0,$t1        # 4
        addu $s1,$t0,$t1        # 4
        sub  $s2,$t0,$t1        # 10
        subu $s3,$t1,$t0        # fffffff6
        and  $s4,$t0,$t1        # 5
        or   $s5,$t0,$t1        # ffffffff
        xor  $s6,$t0,$t1        # fffffffa
        nor  $s7,$t0,$t1        # 0
        slt  $t2,$t1,$t0        # 1 (signed)
        sltu $t3,$t1,$t0        # 0 (unsigned)
        halt
