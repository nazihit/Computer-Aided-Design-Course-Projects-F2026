# Load to $zero: a load into $zero must not be forwarded ($zero is always 0)
# M[4] = 0x00000007 (data50.mem)
        addi $t0,$zero,5
        nop 3
        lw   $zero,4($zero)     # writes nothing
        add  $t1,$t0,$zero      # $zero as rt : expected 5
        lw   $zero,4($zero)
        add  $t2,$zero,$t0      # $zero as rs : expected 5 (reference)
        halt
