# LW to JR: jr must use the DATA loaded by a preceding lw.
# The data address of each lw is chosen equal to a "wrong" code label (XA/XB),
# so if jr receives the lw address instead of the loaded data it lands on a marker.
# Correct: $s0=0 $s1=1 $s2=0 $s3=1     Wrong path additionally sets $s0 / $s2.
        addi $t0,$zero,RA
        sw   $t0,XA($zero)      # M[XA] = RA
        addi $t0,$zero,RB
        sw   $t0,XB($zero)      # M[XB] = RB
        nop 3
# case A: lw immediately followed by jr
        lw   $t1,XA($zero)      # $t1 = RA
        jr   $t1
        nop
XA:     addi $s0,$zero,1        # wrong path only
RA:     addi $s1,$zero,1
# case B: one instruction between lw and jr
        lw   $t2,XB($zero)      # $t2 = RB
        nop
        jr   $t2
        nop
XB:     addi $s2,$zero,1        # wrong path only
RB:     addi $s3,$zero,1
        halt
