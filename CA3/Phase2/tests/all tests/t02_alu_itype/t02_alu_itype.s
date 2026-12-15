# ALU I-type: every immediate ALU op on $t0=0xFFFFFFF0
        addi  $t0,$zero,-16
        nop 3
        addi  $s0,$t0,5         # fffffff5
        addiu $s1,$t0,-1        # ffffffef
        slti  $s2,$t0,-15       # 1
        sltiu $s3,$t0,-1        # 1
        andi  $s4,$t0,0xFF0F    # 0000ff00 (zero-extend)
        ori   $s5,$t0,0x000F    # ffffffff
        xori  $s6,$t0,0xFFFF    # ffff000f
        lui   $s7,0x1234        # 12340000
        halt
