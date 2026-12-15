# Register file: $zero stays 0, edge registers $1/$30/$31 hold values,
# and a value written back is read correctly 3 instructions later (write/read same cycle)
        addi $zero,$zero,0x44   # ignored
        addi $1,$zero,0x11
        addi $30,$zero,0x22
        addi $31,$zero,0x33
        nop 3
        add  $s0,$1,$30         # 33
        add  $s1,$31,$zero      # 33
        addi $t5,$zero,9
        nop 2
        add  $t6,$t5,$zero      # 9
        halt
