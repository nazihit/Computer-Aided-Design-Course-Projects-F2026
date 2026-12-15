# Forwarding: EX/MEM and MEM/WB forwarding to rs and rt, and most-recent priority
        addi $t0,$zero,1
        add  $t1,$t0,$t0        # 2   (EX/MEM -> rs and rt)
        add  $t2,$t1,$t0        # 3   (EX/MEM -> rs, MEM/WB -> rt)
        sub  $t3,$t2,$t1        # 1   (EX/MEM -> rs, MEM/WB -> rt)
        addi $t4,$zero,1
        addi $t4,$t4,1
        addi $t4,$t4,1          # 3   (newest value wins)
        halt
