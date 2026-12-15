# Jump flush: the instruction fetched after J / JR must not take effect
        addi $t0,$zero,0x55
        addi $t1,$zero,L2
        nop 3
        j    L1
        sw   $t0,8($zero)       # flushed: memory unchanged
L1:     jr   $t1
        addi $s0,$zero,1        # flushed: $s0 = 0
L2:     addi $s1,$zero,1
        halt
