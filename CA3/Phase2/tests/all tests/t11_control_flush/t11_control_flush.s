# Control flush: instructions fetched after a taken branch must be flushed
# Data memory must stay unchanged (M[0]=0x22, M[8]=0x17 from data50.mem)
        addi $t0,$zero,0x55
        nop 3
        beq  $zero,$zero,L1     # taken
        addi $t2,$zero,1        # shadow (ALU op): must be flushed (reference)
        nop                     # padding (keeps result independent of branch target)
L1:     beq  $zero,$zero,L2     # taken
        sw   $t0,8($zero)       # shadow (store): must be flushed
        nop                     # padding
L2:     halt
