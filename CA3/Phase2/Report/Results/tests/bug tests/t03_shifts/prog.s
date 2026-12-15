# Shifts: SLL / SRL / SRA must use the shamt field (shamt = 4)
        addi $t0,$zero,-256     # $t0 = 0xFFFFFF00
        addi $t4,$zero,4        # shift amount for SLLV (reference)
        nop 3
        sll  $t1,$t0,4          # expected 0xFFFFF000
        srl  $t2,$t0,4          # expected 0x0FFFFFF0
        sra  $t3,$t0,4          # expected 0xFFFFFFF0
        sllv $t5,$t0,$t4        # expected 0xFFFFF000 (variable shift, reference)
        halt
