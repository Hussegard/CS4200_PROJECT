.text
.globl _start
_start:
    la a0, matrix
    li a1, 32
    li a2, 32
    la a3, sum
    jal ra, sum_columns
    or s11, a0, zero      # keep overflow flag for inspection
    li a7, 93
    ecall
#SECTION 1: UNSIGNED COLUMN SUM

#adds two #'s without using add
#in= a0= x, a1= y
#out= a0= x+y, a1= 1 if it OW
do_add:
    xor t2, t2, t2 #t2 is the OW mark so it = 0
do_add_loop:
    and t0, a0, a1 # t0= the carry
    xor a0,a0, a1 # a0 = sum without carrys
    srli t1, t0,31 # t1= top bit of the carries, carry out of 31 means OW
    or t2, t2, t1 #keep if it was = 1
    slli a1, t0, 1 # a1 =the carries moved up one bit
    bne a1, zero, do_add_loop # go around agin if it goes left
    or a1,t2, zero # a1= OW marker
    ret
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
col_loop: #one pass per column (this is the outside loop)
    bge s2,s1, done # if i greater than or equal to ncol, then every column is ran through, jump to done
    sw zero, 0(s4) # sum[i ] =0
    xor s3, s3, s3 
    or s5,s6, zero

    row_loop: #inner loop
    bge s3, s0, row_done # if k greater than or equal to nrow go to done
    lw a0, 0(s4) #a0 = sum[i] (loading it each time, like the C does)
    lw a1, 0(s5) #a1 = matrix[k][i]

    jal ra, do_add  #a0= sum[i]+ matrix(k,i)
    sw  a0, 0(s4) #write the total back into
    or s8, s8, a1

    or a0, s5, zero # a0 = p
    or a1, s7, zero #a1 =stride
    jal ra, do_add #same column but one row dow

    or s5, a0, zero #p= that new address
    or  a0, s3, zero # a0 =k
    ori a1, zero, 1 #a1 = 1

    jal ra, do_add
    or s3, a0, zero #k=k+ 1
    j row_loop

    row_done: #finished one column, start setting up the next onee
    or  a0, s4, zero # a0 =&sum[i]
    ori a1, zero, 4 #a1 =4
    jal ra, do_add # a0= &sum[i] +4

    or  s4,  a0, zero #S4 pointing to sum[i + 1]
    or  a0, s6, zero #a0= top of col
    ori a1, zero, 4# a1= 4
    
    jal ra, do_add #a0= the next col to the right
    or s6,a0, zero  #s6= top next col
    or a0, s2, zero #a0=i

    ori a1, zero, 1 # a1= 1
    jal ra, do_add #a0= i + 1
    or s2, a0, zero # i= i + 1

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


.data
.org 0x10000
matrix:
  .word 49,83,69,54,100,20,43,27,58,36,91,27,7,46,2,24,39,48,52,16,70,47,33,66,3,92,4,73,89,33,32,80
  .word 32,9,45,5,55,100,4,29,50,70,16,17,5,40,74,59,71,94,36,82,13,58,64,88,59,6,57,83,22,8,46,80
  .word 49,49,70,45,26,76,91,12,23,69,76,60,44,31,1,94,53,30,80,21,25,78,62,78,46,41,56,83,16,80,48,55
  .word 15,7,43,26,89,28,98,19,55,31,67,50,62,37,21,4,54,95,40,51,14,36,28,95,98,90,37,2,77,33,45,54
  .word 0,97,44,63,15,21,72,61,31,9,80,45,11,66,15,8,43,96,15,42,76,55,76,20,1,38,19,29,75,38,63,72
  .word 10,95,55,7,65,91,82,77,97,64,22,52,13,57,4,58,51,26,81,15,35,10,61,87,44,43,41,4,38,24,83,68
  .word 50,30,30,52,21,79,48,86,52,86,58,94,37,61,81,19,73,32,77,58,35,82,43,71,1,69,61,100,30,92,45,64
  .word 90,39,7,2,47,16,44,70,76,55,89,76,41,12,18,25,58,90,19,50,95,41,98,9,47,41,5,73,94,53,82,53
  .word 69,46,9,93,83,20,75,65,18,59,92,93,78,38,22,40,95,76,43,54,13,49,44,5,0,27,14,71,40,94,13,75
  .word 16,71,75,61,14,0,83,43,99,72,66,6,81,56,34,17,79,29,8,35,77,8,87,73,73,100,73,49,60,42,98,38
  .word 30,41,71,31,93,61,50,62,23,53,51,53,73,35,84,58,2,41,27,92,34,26,25,83,48,46,21,27,92,61,4,11
  .word 86,96,59,10,55,13,93,5,37,58,13,85,2,4,11,16,7,84,73,60,52,64,33,41,30,35,8,83,35,4,57,23
  .word 96,85,19,21,22,37,26,6,44,26,26,96,25,22,85,9,98,22,44,46,93,71,99,99,67,72,48,51,97,93,52,47
  .word 54,41,79,2,87,39,55,2,31,91,5,2,10,86,42,70,38,74,81,82,21,45,41,57,49,65,92,9,43,45,10,97
  .word 28,86,40,62,65,3,84,78,40,86,45,92,43,21,41,48,92,9,70,37,8,67,85,20,82,38,45,52,19,97,85,97
  .word 3,89,53,64,28,38,50,9,99,54,45,62,78,20,84,96,97,64,95,43,47,40,78,54,22,44,82,44,11,35,36,32
  .word 27,36,15,56,40,6,66,26,55,62,52,80,44,89,90,43,12,54,44,36,97,0,48,88,10,44,76,8,20,88,29,31
  .word 21,74,14,50,8,76,56,4,35,47,55,96,77,99,71,81,30,18,93,20,90,2,53,25,79,68,36,49,13,68,55,50
  .word 69,28,61,39,81,97,79,47,1,84,39,4,76,11,54,10,80,89,82,37,25,10,50,17,0,33,37,93,62,6,44,29
  .word 61,58,22,73,38,70,49,65,8,98,45,53,66,73,63,44,20,52,50,25,71,69,26,0,62,40,38,99,36,77,0,3
  .word 20,43,3,58,39,2,18,59,12,10,4,54,100,34,68,49,39,3,88,17,95,13,45,47,97,57,83,23,31,72,82,18
  .word 5,38,34,78,28,27,30,24,67,50,12,82,10,46,17,57,56,77,31,88,41,68,43,63,91,70,51,65,61,37,26,58
  .word 22,29,49,1,18,70,95,81,92,24,36,40,59,35,12,36,45,59,75,68,59,97,14,6,14,100,11,5,69,43,57,72
  .word 9,18,99,18,66,85,16,55,42,70,45,26,2,23,49,71,36,63,43,41,80,30,75,100,44,44,27,67,83,90,20,15
  .word 43,71,23,75,14,76,50,63,1,57,26,35,17,97,56,19,76,4,77,15,83,67,18,88,59,7,81,31,86,52,19,88
  .word 7,13,54,73,95,5,59,74,87,12,13,98,32,72,44,81,52,17,24,57,65,26,6,93,36,43,11,88,6,79,24,1
  .word 93,6,43,0,38,1,2,5,71,69,62,50,41,86,67,88,20,34,27,52,54,77,17,24,50,3,13,71,29,37,93,92
  .word 51,5,17,49,19,3,85,40,41,67,20,31,72,5,27,39,6,58,10,34,57,68,97,98,50,48,27,93,42,97,28,15
  .word 61,52,34,8,1,24,61,90,77,30,53,5,32,64,100,81,70,10,91,76,49,82,81,95,11,68,87,71,71,42,47,62
  .word 41,11,88,83,8,97,47,63,51,83,1,68,0,86,45,47,56,26,30,29,80,73,88,9,7,42,97,33,68,74,23,63
  .word 41,87,15,3,38,17,40,4,79,100,86,46,44,47,98,11,10,100,41,38,72,91,58,44,35,21,69,2,99,86,43,70
  .word 72,31,73,21,100,72,98,89,73,98,22,40,91,12,71,62,90,58,79,26,19,36,0,53,22,59,71,87,96,71,35,74
sum:
  .space 128
