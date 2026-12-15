# Stores: store with forwarded data, base+negative offset, load -> store data
        addi $t0,$zero,0x55
        sw   $t0,0($zero)       # M[0]=55  (data forwarded from previous addi)
        addi $t1,$zero,16
        nop 3
        sw   $t1,-4($t1)        # M[12]=10
        lw   $t2,8($zero)       # 17
        sw   $t2,20($zero)      # M[20]=17 (load -> store data)
        halt
