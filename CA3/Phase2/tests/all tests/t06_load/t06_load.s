# Load: lw values from data50.mem, load-use stall, negative offset
# data50.mem: M[0]=22 M[4]=7 M[8]=17 M[12]=20
        lw   $t0,0($zero)       # 22
        lw   $t1,4($zero)       # 7
        add  $t2,$t0,$t1        # 29  (load-use on rt)
        addi $t3,$zero,12
        nop 3
        lw   $t4,-4($t3)        # 17
        lw   $t5,12($zero)      # 20
        add  $t6,$t5,$zero      # 20  (load-use on rs)
        halt
