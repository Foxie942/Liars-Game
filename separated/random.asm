.include "constants.asm"

# Random number module
#
# random_generator: $v0 = random number from 1 to 100 (the secret)
# random_lie_index: $v0 = random guess index from 0 to maxGuesses-1

.data
rng_seeded: .word 0

.text
.globl random_generator, random_lie_index, random_range

# seed_random: seeds the generator from the clock the first time it runs
seed_random:
    lw $t0, rng_seeded
    bnez $t0, seed_random_done
    li $v0, 30                  # system time
    syscall
    move $a1, $a0               # seed
    li $a0, 0                   # generator id
    li $v0, 40                  # set seed
    syscall
    li $t0, 1
    sw $t0, rng_seeded
seed_random_done:
    jr $ra

# random_range: $a0 = low, $a1 = high, $v0 = random number from low to high
random_range:
    addiu $sp, $sp, -12
    sw $ra, 8($sp)
    sw $s0, 4($sp)
    sw $s1, 0($sp)
    move $s0, $a0               # low
    move $s1, $a1               # high
    jal seed_random
    subu $t0, $s1, $s0
    addiu $t0, $t0, 1           # number of values in the range
    blez $t0, random_range_bad  # empty range
    li $a0, 0                   # generator id
    move $a1, $t0               # upper bound (exclusive)
    li $v0, 42
    syscall                     # $a0 = 0 to count-1
    addu $v0, $a0, $s0          # shift into low..high
    j random_range_done
random_range_bad:
    move $v0, $s0
random_range_done:
    lw $s1, 0($sp)
    lw $s0, 4($sp)
    lw $ra, 8($sp)
    addiu $sp, $sp, 12
    jr $ra

# random_generator: $v0 = random number from MIN_NUMBER to MAX_NUMBER
random_generator:
    addiu $sp, $sp, -4
    sw $ra, 0($sp)
    li $a0, MIN_NUMBER
    li $a1, MAX_NUMBER
    jal random_range
    lw $ra, 0($sp)
    addiu $sp, $sp, 4
    jr $ra

# random_lie_index: $v0 = random zero-based guess index (0 to maxGuesses-1)
random_lie_index:
    addiu $sp, $sp, -4
    sw $ra, 0($sp)
    li $a0, 0
    lw $a1, maxGuesses
    addiu $a1, $a1, -1
    jal random_range
    lw $ra, 0($sp)
    addiu $sp, $sp, 4
    jr $ra
