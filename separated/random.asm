.include "constants.asm"

# Random number module
#
# Public procedures (.globl):
#   random_generator:  no args; $v0 = random number in MIN_NUMBER..MAX_NUMBER
#                      (1..100). Use for the secret number.
#   random_lie_index:  no args; $v0 = random zero-based guess index in
#                      0..maxGuesses-1. Use for lieIndex.

.data
rng_seeded: .word 0

.text
.globl random_generator, random_lie_index

# seed_random ()
seed_random:
    lw $t0, rng_seeded
    bnez $t0, seed_random_done
    li $v0, 30                  # system time: $a0 = low 32 bits
    syscall
    move $a1, $a0               # seed = low time bits
    li $a0, 0                   # generator id 0 (used for all numbers)
    li $v0, 40                  # set seed
    syscall
    li $t0, 1
    sw $t0, rng_seeded
seed_random_done:
    jr $ra

# random_range ($a0 = low, $a1 = high) -> $v0
random_range:
    addiu $sp, $sp, -12
    sw $ra, 8($sp)
    sw $s0, 4($sp)
    sw $s1, 0($sp)
    move $s0, $a0               # low
    move $s1, $a1               # high
    jal seed_random             # no-op after the first call
    subu $t0, $s1, $s0
    addiu $t0, $t0, 1           # count of values in the range
    blez $t0, random_range_bad  # empty range: syscall 42 would fault
    li $a0, 0                   # same generator id that was seeded
    move $a1, $t0               # exclusive upper bound
    li $v0, 42
    syscall                     # $a0 = 0 .. count-1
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

# random_generator () -> $v0 in MIN_NUMBER..MAX_NUMBER
random_generator:
    addiu $sp, $sp, -4
    sw $ra, 0($sp)
    li $a0, MIN_NUMBER
    li $a1, MAX_NUMBER
    jal random_range
    lw $ra, 0($sp)
    addiu $sp, $sp, 4
    jr $ra

# random_lie_index () -> $v0 in 0..maxGuesses-1 (zero-based)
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
