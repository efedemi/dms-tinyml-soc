# =============================================================================
# firmware.s  -  runs on the RV32I CPU. For three driver-monitoring feature
# vectors it loads the features into the memory-mapped NN accelerator, starts
# inference, waits for done, reads the predicted driver state, and stores it to
# RAM. Expected results: RAM[0]=0 (ALERT), RAM[1]=1 (DROWSY), RAM[2]=2 (DISTRACTED)
#
#   NN accelerator (base 0x8000_0000): feat 0x00..0x14, CTRL 0x20, STATUS 0x24,
#   RESULT 0x28.
# =============================================================================
    lui  x1, 0x80000        # x1 = NN accelerator base

# ---- vector 0: ALERT [10,8,10,8,15,10] ----
    addi x2, x0, 10
    sw   x2, 0(x1)
    addi x2, x0, 8
    sw   x2, 4(x1)
    addi x2, x0, 10
    sw   x2, 8(x1)
    addi x2, x0, 8
    sw   x2, 12(x1)
    addi x2, x0, 15
    sw   x2, 16(x1)
    addi x2, x0, 10
    sw   x2, 20(x1)
    addi x2, x0, 1
    sw   x2, 32(x1)         # start
poll0:
    lw   x3, 36(x1)
    beq  x3, x0, poll0
    lw   x4, 40(x1)         # read predicted class
    sw   x4, 0(x0)          # RAM[0]

# ---- vector 1: DROWSY [78,72,62,22,45,66] ----
    addi x2, x0, 78
    sw   x2, 0(x1)
    addi x2, x0, 72
    sw   x2, 4(x1)
    addi x2, x0, 62
    sw   x2, 8(x1)
    addi x2, x0, 22
    sw   x2, 12(x1)
    addi x2, x0, 45
    sw   x2, 16(x1)
    addi x2, x0, 66
    sw   x2, 20(x1)
    addi x2, x0, 1
    sw   x2, 32(x1)
poll1:
    lw   x3, 36(x1)
    beq  x3, x0, poll1
    lw   x4, 40(x1)
    sw   x4, 4(x0)          # RAM[1]

# ---- vector 2: DISTRACTED [12,10,32,82,78,12] ----
    addi x2, x0, 12
    sw   x2, 0(x1)
    addi x2, x0, 10
    sw   x2, 4(x1)
    addi x2, x0, 32
    sw   x2, 8(x1)
    addi x2, x0, 82
    sw   x2, 12(x1)
    addi x2, x0, 78
    sw   x2, 16(x1)
    addi x2, x0, 12
    sw   x2, 20(x1)
    addi x2, x0, 1
    sw   x2, 32(x1)
poll2:
    lw   x3, 36(x1)
    beq  x3, x0, poll2
    lw   x4, 40(x1)
    sw   x4, 8(x0)          # RAM[2]

done:
    jal  x0, done          # halt
