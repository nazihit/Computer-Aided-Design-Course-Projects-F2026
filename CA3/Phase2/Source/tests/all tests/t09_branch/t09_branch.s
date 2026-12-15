# Branch: BEQ / BNE target = PC+4 + (imm<<2)
# The instruction just before each target label must be skipped.
        addi $t0,$zero,1
        nop 3
        beq  $zero,$zero,L1     # taken
        nop
        addi $s0,$zero,1        # at L1-4 : must NOT execute
L1:     addi $s1,$zero,1        # must execute
        bne  $t0,$zero,L2       # taken
        nop
        addi $s2,$zero,1        # at L2-4 : must NOT execute
L2:     addi $s3,$zero,1        # must execute
        halt
