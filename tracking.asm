###############################################################################
# tracking.asm  -  Liar's Number, Person 3: Hint tracking and rule-out counts
# Author: ______________________
#
# Uses these shared labels from main.asm (Section 2.1 of the work plan):
#   guessCount (.word), guesses (.space 48), hints (.space 48), ruleOut (.space 400)
#
# Procedures:
#   record_guess   in:  $a0 = guess, $a1 = hint (1 Higher, -1 Lower, 0 Correct)
#                  out: none (saves the guess and hint, adds 1 to guessCount)
#   update_counts  in:  $a0 = guess g, $a1 = hint
#                  out: none (adds 1 to ruleOut[n-1] for every n the hint rules out)
#   is_guessed     in:  $a0 = n
#                  out: $v0 = 1 if n was already guessed, else 0
#   count_possible in:  none
#                  out: $v0 = how many numbers have ruleOut <= 1 and were not guessed
###############################################################################

        .text
        .globl record_guess, update_counts, is_guessed, count_possible

# -----------------------------------------------------------------------------
# record_guess: guesses[guessCount] = guess, hints[guessCount] = hint, guessCount++
# -----------------------------------------------------------------------------
record_guess:
        lw   $t0, guessCount        # $t0 = how many guesses so far
        sll  $t1, $t0, 2            # $t1 = guessCount * 4 (byte offset of next slot)

        la   $t2, guesses
        add  $t2, $t2, $t1          # address of guesses[guessCount]
        sw   $a0, 0($t2)            # store the guess

        la   $t2, hints
        add  $t2, $t2, $t1          # address of hints[guessCount]
        sw   $a1, 0($t2)            # store the hint

        addi $t0, $t0, 1            # guessCount++
        sw   $t0, guessCount
        jr   $ra

# -----------------------------------------------------------------------------
# update_counts: for n = 1..100
#   hint =  1 (Higher): secret is above g, so every n <= g is ruled out
#   hint = -1 (Lower):  secret is below g, so every n >= g is ruled out
#   hint =  0 (Correct): nothing changes
# -----------------------------------------------------------------------------
update_counts:
        beq  $a1, $zero, uc_done    # Correct -> nothing to rule out
        la   $t0, ruleOut           # $t0 = base address of ruleOut
        li   $t1, 1                 # $t1 = n, starts at 1
        li   $t3, 1                 # constant 1, to compare with the hint

uc_loop:
        bgt  $t1, 100, uc_done      # stop after n = 100
        beq  $a1, $t3, uc_higher    # hint is Higher?

        # hint is Lower: rule out n >= g
        blt  $t1, $a0, uc_next      # n < g -> not ruled out
        j    uc_add

uc_higher:
        # hint is Higher: rule out n <= g
        bgt  $t1, $a0, uc_next      # n > g -> not ruled out

uc_add:
        addi $t2, $t1, -1           # index = n - 1
        sll  $t2, $t2, 2            # byte offset = index * 4
        add  $t2, $t0, $t2          # address of ruleOut[n-1]
        lw   $t4, 0($t2)
        addi $t4, $t4, 1            # ruleOut[n-1]++
        sw   $t4, 0($t2)

uc_next:
        addi $t1, $t1, 1            # n++
        j    uc_loop

uc_done:
        jr   $ra

# -----------------------------------------------------------------------------
# is_guessed: search the first guessCount entries of guesses for n
# -----------------------------------------------------------------------------
is_guessed:
        lw   $t0, guessCount        # $t0 = how many guesses to check
        la   $t1, guesses           # $t1 = pointer into guesses
        li   $t2, 0                 # $t2 = i

ig_loop:
        bge  $t2, $t0, ig_no        # checked them all -> not found
        lw   $t3, 0($t1)            # $t3 = guesses[i]
        beq  $t3, $a0, ig_yes       # match -> already guessed
        addi $t1, $t1, 4            # next word
        addi $t2, $t2, 1            # i++
        j    ig_loop

ig_yes:
        li   $v0, 1
        jr   $ra
ig_no:
        li   $v0, 0
        jr   $ra

# -----------------------------------------------------------------------------
# count_possible: count n in 1..100 with ruleOut[n-1] <= 1 and not guessed.
# It calls is_guessed, so it saves $ra and the $s registers it uses on the stack.
# (Only one hint is a lie, so the real secret can never have ruleOut above 1.)
# -----------------------------------------------------------------------------
count_possible:
        addi $sp, $sp, -16
        sw   $ra, 12($sp)
        sw   $s0, 8($sp)
        sw   $s1, 4($sp)
        sw   $s2, 0($sp)

        li   $s0, 1                 # $s0 = n
        li   $s1, 0                 # $s1 = count
        la   $s2, ruleOut           # $s2 = pointer to ruleOut[n-1]

cp_loop:
        bgt  $s0, 100, cp_done
        lw   $t0, 0($s2)            # $t0 = ruleOut[n-1]
        bgt  $t0, 1, cp_next        # ruled out twice or more -> impossible
        move $a0, $s0
        jal  is_guessed             # already guessed -> not the secret
        bne  $v0, $zero, cp_next
        addi $s1, $s1, 1            # still possible -> count it

cp_next:
        addi $s0, $s0, 1            # n++
        addi $s2, $s2, 4            # next ruleOut word
        j    cp_loop

cp_done:
        move $v0, $s1               # return the count

        lw   $s2, 0($sp)
        lw   $s1, 4($sp)
        lw   $s0, 8($sp)
        lw   $ra, 12($sp)
        addi $sp, $sp, 16
        jr   $ra
