# LW to branch: branch must compare the loaded value (M[4]=7, M[8]=17)
# Correct: $s0=0 $s1=1 $s2=0 $s3=1 (a nop sits before each label)
        addi $t1,$zero,7
        nop 3
        lw   $t0,4($zero)
        beq  $t0,$t1,L1         # taken (lw right before)
        addi $s0,$zero,1
        nop
L1:     addi $s1,$zero,1
        lw   $t2,8($zero)
        nop
        bne  $t2,$t1,L2         # taken (one instruction gap)
        addi $s2,$zero,1
        nop
L2:     addi $s3,$zero,1
        halt
