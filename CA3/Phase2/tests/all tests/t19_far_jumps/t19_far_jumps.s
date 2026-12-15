# Far jumps: JAL to an address ~4 KB away and J back
        jal  FAR                # $ra = 4
        addi $s0,$zero,1        # skipped
BACK:   addi $s2,$zero,1
        halt
        nop 1000
FAR:    addi $s1,$zero,1        # at 0xFB0
        j    BACK
