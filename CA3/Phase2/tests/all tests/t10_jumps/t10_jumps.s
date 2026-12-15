# Jumps: J, JAL (link in $ra) and JR $ra return
        j    L1
        addi $s0,$zero,1        # skipped
L1:     jal  F                  # $ra = 0x0C
        addi $s2,$zero,1        # runs after return
        halt
F:      addi $s1,$zero,1
        jr   $ra
        addi $s3,$zero,1        # skipped
