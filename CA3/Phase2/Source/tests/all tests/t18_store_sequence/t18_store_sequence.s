# Store sequence: back-to-back stores, overwrite, then load back
        addi $t0,$zero,1
        addi $t1,$zero,2
        addi $t2,$zero,3
        nop 3
        sw   $t0,0($zero)
        sw   $t1,4($zero)
        sw   $t2,8($zero)
        sw   $t1,0($zero)       # overwrite: M[0]=2
        lw   $t3,0($zero)       # 2
        lw   $t4,8($zero)       # 3
        add  $t5,$t3,$t4        # 5
        halt
