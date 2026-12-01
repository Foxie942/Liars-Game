.include "constants.asm"

# tracking.asm - Person 3 - Trinity Stamps 
# Hink tracking and rule out for Liar's Number Game 

        .text
        .globl record_guess, update_counts, is_guessed, lie_reached, call_the_lie

# record_guess: $a0 = guess, $a1 = hint 
record_guess:
        lw   $t0, guessCount      # how many guesses so far
        sll  $t1, $t0, 2          # offset = guessCount * 4

        la   $t2, guesses
        add  $t2, $t2, $t1        # address of guesses[guessCount]
        sw   $a0, 0($t2)          # save the guess

        la   $t2, hints
        add  $t2, $t2, $t1        # address of hints[guessCount]
        sw   $a1, 0($t2)          # save the hint

        addi $t0, $t0, 1          # guessCount++
        sw   $t0, guessCount
        jr   $ra

# update_counts: $a0 = guess, $a1 = hint 
update_counts:
        beq  $a1, $zero, uc_done  # Correct: nothing ruled out
        la   $t0, ruleOut         # start of ruleOut
        li   $t1, 1               # n = 1
        li   $t3, 1               # the number 1, to compare with hint

uc_loop:
        bgt  $t1, 100, uc_done    # stop after n = 100
        beq  $a1, $t3, uc_higher  # hint is Higher?

        blt  $t1, $a0, uc_next    # Lower: skip if n < guess
        j    uc_add

uc_higher:
        bgt  $t1, $a0, uc_next    # Higher: skip if n > guess

uc_add:
        addi $t2, $t1, -1         # index = n - 1
        sll  $t2, $t2, 2          # offset = index * 4
        add  $t2, $t0, $t2        # address of ruleOut[n-1]
        lw   $t4, 0($t2)
        addi $t4, $t4, 1          # add 1
        sw   $t4, 0($t2)

uc_next:
        addi $t1, $t1, 1          # n++
        j    uc_loop

uc_done:
        jr   $ra

# is_guessed: $a0 = n, returns $v0 = 1 or 0 
is_guessed:
        lw   $t0, guessCount      # how many to check
        la   $t1, guesses         # pointer to guesses[0]
        li   $t2, 0               # i = 0

ig_loop:
        bge  $t2, $t0, ig_no      # checked all: not found
        lw   $t3, 0($t1)          # guesses[i]
        beq  $t3, $a0, ig_yes     # match
        addi $t1, $t1, 4          # next guess
        addi $t2, $t2, 1          # i++
        j    ig_loop

ig_yes:
        li   $v0, 1
        jr   $ra
ig_no:
        li   $v0, 0
        jr   $ra

# count_possible: returns $v0 = count 
count_possible:
        addi $sp, $sp, -16        # make room on the stack
        sw   $ra, 12($sp)
        sw   $s0, 8($sp)
        sw   $s1, 4($sp)
        sw   $s2, 0($sp)

        li   $s0, 1               # n = 1
        li   $s1, 0               # count = 0
        la   $s2, ruleOut         # pointer to ruleOut[0]

cp_loop:
        bgt  $s0, 100, cp_done
        lw   $t0, 0($s2)          # ruleOut[n-1]
        bgt  $t0, 1, cp_next      # ruled out 2+ times: skip
        move $a0, $s0
        jal  is_guessed
        bne  $v0, $zero, cp_next  # already guessed: skip
        addi $s1, $s1, 1          # still possible: count it

cp_next:
        addi $s0, $s0, 1          # n++
        addi $s2, $s2, 4          # next ruleOut word
        j    cp_loop

cp_done:
        move $v0, $s1             # return the count
        lw   $s2, 0($sp)
        lw   $s1, 4($sp)
        lw   $s0, 8($sp)
        lw   $ra, 12($sp)
        addi $sp, $sp, 16
        jr   $ra
        
#call_the_lie: bonus round after the game
        .data
cl_none:  .asciiz "\nThe lie never came up this game.\n"
cl_ask1:  .asciiz "\nWhich guess do you think was the lie? (1-"
cl_ask2:  .asciiz "): "
cl_yes:   .asciiz "You caught it! +25\n"
cl_no:    .asciiz "Nope, the lie was guess "
cl_end:   .asciiz ".\n"

        .text
# lie_reached: no input, returns $v0 = 1 if a lie was actually shown this
# round (so call_the_lie will ask), else 0. Clobbers $t0-$t3.
lie_reached:
        lw   $t0, lieIndex          # which guess was the lie (0-based)
        lw   $t1, guessCount
        bge  $t0, $t1, lr_no        # game ended before the lie round

        la   $t2, hints             # was the lie-round guess correct?
        sll  $t3, $t0, 2
        add  $t2, $t2, $t3
        lw   $t2, 0($t2)
        beq  $t2, $zero, lr_no      # won on that guess: no lie happened
        li   $v0, 1
        jr   $ra
lr_no:
        li   $v0, 0
        jr   $ra

# call_the_lie: no input; asks which guess was the lie, sets lieCaught if right
call_the_lie:
        addi $sp, $sp, -4
        sw   $ra, 0($sp)
        jal  lie_reached
        beq  $v0, $zero, cl_never   # lie never came up: skip the question

cl_ask:
        li   $v0, 4
        la   $a0, cl_ask1
        syscall
        li   $v0, 1
        lw   $a0, guessCount        # print k
        syscall
        li   $v0, 4
        la   $a0, cl_ask2
        syscall
        li   $v0, 5                 # read the player's answer
        syscall
        lw   $t1, guessCount
        blt  $v0, 1, cl_ask         # below 1: ask again
        bgt  $v0, $t1, cl_ask       # above k: ask again

        lw   $t0, lieIndex
        addi $t0, $t0, 1            # lie as guess number 1..k
        bne  $v0, $t0, cl_wrong

        li   $t2, 1                 # correct!
        sw   $t2, lieCaught         # player identified the lie
        li   $v0, 4
        la   $a0, cl_yes
        syscall
        j    cl_return

cl_wrong:
        li   $v0, 4
        la   $a0, cl_no
        syscall
        li   $v0, 1
        move $a0, $t0               # show the real lie guess
        syscall
        li   $v0, 4
        la   $a0, cl_end
        syscall
        j    cl_return

cl_never:
        li   $v0, 4
        la   $a0, cl_none
        syscall
cl_return:
        lw   $ra, 0($sp)
        addi $sp, $sp, 4
        jr   $ra