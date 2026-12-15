# ALU to JR: jr uses a register produced by the previous ALU instruction
# Correct: $s0=0 $s1=1 $s2=0 $s3=1
        addi $t0,$zero,T1
        jr   $t0                # no gap
        addi $s0,$zero,1        # skipped
T1:     addi $s1,$zero,1
        addi $t1,$zero,T2
        nop
        jr   $t1                # one instruction gap
        addi $s2,$zero,1        # skipped
T2:     addi $s3,$zero,1
        halt
