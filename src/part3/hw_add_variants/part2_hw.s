# Part 2 with hardware add (derived from part2.s)
sum_columns:
    addi sp, sp, -48 # make room
    sw ra, 44(sp)
    sw s0, 40(sp) #s0= nrow

    sw s1, 36(sp) # s1= ncol
    sw s2, 32(sp) #s2= i
    sw s3, 28(sp) #s3= k

    sw s4, 24(sp) #s4= point to sum[k]
    sw s5, 20(sp) #s5= point to matrix[i][k]
    sw s6, 16(sp) #sum array
    sw s7, 12(sp) #s7= OW marker

    or s0, a1, zero
    or s1, a2, zero
    or s5, a0, zero #s5 =&matrix(0,0)

    or s6, a3, zero # s6= &sum[0] (starting array pos)
    xor s2, s2, s2
    xor s7, s7, s7 #


row_loop:
    bge s2, s0, done
    xor s3, s3, s3            # k = 0
    or s4, s6, zero           # q = &sum[0]
col_loop:
    bge s3, s1, col_done
    lw a0, 0(s4)              # sum[k]
    lw a1, 0(s5)              # matrix[i][k]
    add t0, a0, a1            # HARDWARE ADD (was: jal do_add)
    sltu t1, t0, a0           # unsigned overflow flag
    sw t0, 0(s4)
    or s7, s7, t1
    addi s5, s5, 4            # p += 4   (was: do_add)
    addi s4, s4, 4            # q += 4   (was: do_add)
    addi s3, s3, 1            # k++      (was: do_add)
    j col_loop
col_done:
    addi s2, s2, 1            # i++      (was: do_add)
    j row_loop

done:
    or a0, s7, zero #a0 holds OW mark

    #load the previously stored registers
    lw ra, 44(sp)

    lw s0, 40(sp)
    lw s1, 36(sp)
    lw s2, 32(sp)
    lw s3, 28(sp)

    lw s4, 24(sp)
    lw s5, 20(sp)
    lw s6, 16(sp)
    lw s7, 12(sp)

    addi sp, sp, 48
    ret
