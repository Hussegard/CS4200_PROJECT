# Part 1 with hardware add (derived from part1.s)
sum_columns:
    addi sp, sp, -48 #make room stack for 10 words 
    sw ra, 44(sp) #save ra
    sw s0, 40(sp) #s0

    sw s1, 36(sp) #s1=ncol
    sw s2, 32(sp) #s2 =i
    sw s3, 28(sp) #s3=k
    sw s4, 24(sp)  #s4=pointer to sum of i

    sw s5, 20(sp) #s5= pointer to matrix(k,i)
    sw s6, 16(sp) #s6 is thestart of the column that we're on
    sw s7, 12(sp) #s7 is for row
    sw s8, 8(sp) #s8 is for the iverflow

    or s0,a1, zero #s0 = nrow (overriding a1 so copy it now)
    or s1, a2, zero
    or s6, a0, zero #s6= &matrix (0,0) starts at base

    or s4, a3, zero #s4 =&sum of 0
    slli s7, s1, 2 #stride= ncol * 4
    xor s2, s2, s2 #i =0 (xor a reg withitself = 0)

    xor s8, s8, s8 #overflow flag = 0

col_loop:
    bge s2, s1, done
    sw zero, 0(s4)            # sum[i] = 0
    xor s3, s3, s3            # k = 0
    or s5, s6, zero           # p = &matrix[0][i]
row_loop:
    bge s3, s0, row_done
    lw a0, 0(s4)              # sum[i]
    lw a1, 0(s5)              # matrix[k][i]
    add t0, a0, a1            # HARDWARE ADD (was: jal do_add)
    sltu t1, t0, a0           # carry-out / unsigned overflow flag
    sw t0, 0(s4)
    or s8, s8, t1
    add s5, s5, s7            # p += stride   (was: do_add)
    addi s3, s3, 1            # k++           (was: do_add)
    j row_loop
row_done:
    addi s4, s4, 4            # &sum[i+1]     (was: do_add)
    addi s6, s6, 4            # next column   (was: do_add)
    addi s2, s2, 1            # i++           (was: do_add)
    j col_loop

done:
    or a0, s8, zero # put the overflow flag in a0 as the return value
    lw ra, 44(sp) # restore all s registers and saved registers in general (same offset as saved)
    lw s0, 40(sp)

    lw s1, 36(sp)
    lw s2, 32(sp)
    lw s3, 28(sp)

    lw s4, 24(sp)
    lw s5, 20(sp)
    lw s6, 16(sp)

    lw s7,12(sp)
    lw s8, 8(sp)
    addi sp,sp, 48
    ret
