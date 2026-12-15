# t0=0x12345678 t1=0x9ABCDEF0 t2=-1 t3=0x80000000; shift amounts: t4=4 t5=36(low5=4) t6=31 t7=32(low5=0) t8=0xFFFFFFE1(low5=1)
        lui $t0,0x1234
        lui $t1,0x9abc
        addi $t2,$zero,-1
        lui $t3,0x8000
        addi $t4,$zero,4
        addi $t5,$zero,36
        addi $t6,$zero,31
        addi $t7,$zero,32
        addi $t8,$zero,-31
        nop
        nop
        nop
        ori $t0,$t0,0x5678
        ori $t1,$t1,0xdef0
        nop
        nop
        nop
        sll $s0,$t0,4
        sll $s1,$t0,0               # shamt 0
        sll $s2,$t0,31
        srl $s3,$t1,4               # zero fill
        srl $s4,$t1,31
        srl $s5,$t1,0
        sra $s6,$t1,4               # sign fill
        sra $s7,$t1,31              # 0xFFFFFFFF
        sra $at,$t0,4               # positive
        sra $v0,$t3,1               # 0xC0000000
        srl $v1,$t3,1               # 0x40000000
        sllv $a0,$t0,$t4            # amount from rs (t4=4)
        sllv $a1,$t0,$t5            # amount = low 5 bits of 36 = 4
        srlv $a2,$t1,$t5
        srav $a3,$t1,$t5
        sllv $k0,$t0,$t6            # 31
        srlv $k1,$t1,$t6
        srav $gp,$t1,$t6
        sllv $sp,$t0,$t7            # 32 -> low5 = 0 -> unchanged
        srlv $ra,$t1,$t8            # low5 = 1
        srav $fp,$t1,$t8
        halt                        # end of program (j to itself)
