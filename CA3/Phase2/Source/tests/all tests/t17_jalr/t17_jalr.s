# JALR: jalr rd,rs must write PC+4 into rd and jump to rs
        addi $t0,$zero,T
        nop 3
J:      jalr $s0,$t0            # $s0 = J+4 = 0x14
        nop
        addi $s1,$zero,1        # skipped
T:      addi $s2,$zero,1        # jump target
        halt
