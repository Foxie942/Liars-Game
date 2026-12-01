.include "constants.asm"

# Author: Micah Gordon (P6)
# Module: Hint log, end screen, score
#
# Requires shared.asm (constants + shared data).
#
# Public procedures (.globl):
#   print_round_summary:  no args; prints all nonzero hints on one line
#   end_game:             $a0 = 1 won / 0 lost; full end-of-round sequence
#
# end_game order:
#   1. result message + sound
#   2. if lie_reached (tracking.asm): print_history with the marker HIDDEN,
#      so the player can see the numbered guesses (skipped if no lie was shown)
#   3. call_the_lie (tracking.asm): asks the player; sets lieCaught = 1 ONLY
#      if they identified the lie correctly
#   4. print_history with the marker SHOWN: reveals the lie only AFTER the
#      player has answered
#   5. compute_score + breakdown (so the lie bonus is in the total)

.data
summaryText: .asciiz "Hints so far: "
higherMark: .asciiz ">"
lowerMark: .asciiz "<"
spaceText: .asciiz "  "
newlineText: .asciiz "\n"
guessText: .asciiz "Guess "
colonText: .asciiz ": "
arrowText: .asciiz " -> "
higherText: .asciiz "Higher"
lowerText: .asciiz "Lower"
correctText: .asciiz "Correct"
lieText: .asciiz " <-- LIE"
winText: .asciiz "You got it in "
winEndText: .asciiz " guesses!\n"
loseText: .asciiz "Out of guesses! The number was "
loseEndText: .asciiz ".\n"
winBonusText: .asciiz "Win bonus:        "
unusedText: .asciiz "Unused guesses:   "
timesText: .asciiz " x "
equalsText: .asciiz " = "
lieBonusText: .asciiz "Caught the lie:   "
difficultyText: .asciiz "Difficulty:       x"
easyText: .asciiz " (Easy)"
normalText: .asciiz " (Normal)"
hardText: .asciiz " (Hard)"
totalText: .asciiz "TOTAL SCORE:      "
newBestText: .asciiz "New best!\n"

.text
.globl print_round_summary, end_game

# print_round_summary ()
# Prints all nonzero hints for recorded guesses, on one line.
print_round_summary:
    li $v0, 4
    la $a0, summaryText
    syscall
    li $t0, 0
    lw $t1, guessCount
summary_loop:
    bge $t0, $t1, summary_done
    sll $t2, $t0, 2
    lw $t3, hints($t2)
    beqz $t3, summary_next
    li $v0, 4
    bltz $t3, summary_lower
    la $a0, higherMark
    j summary_mark
summary_lower:
    la $a0, lowerMark
summary_mark:
    syscall
    li $v0, 1
    lw $a0, guesses($t2)
    syscall
    li $v0, 4
    la $a0, spaceText
    syscall
summary_next:
    addiu $t0, $t0, 1
    j summary_loop
summary_done:
    li $v0, 4
    la $a0, newlineText
    syscall
    jr $ra

# print_history ($a0 = show lie marker: 1 show, 0 hide)
# Prints one line per guess; lieIndex is zero-based.
# The LIE marker is only printed when $a0 = 1, and only for a guess that
# received a nonzero hint: a correct guess (hint 0) is never a lie, even if
# it sits at lieIndex. Pass 0 to list the guesses without giving the lie away.
print_history:
    move $t8, $a0
    li $t0, 0
    lw $t1, guessCount
    lw $t7, lieIndex
history_loop:
    bge $t0, $t1, history_done
    sll $t2, $t0, 2
    li $v0, 4
    la $a0, guessText
    syscall
    li $v0, 1
    addiu $a0, $t0, 1
    syscall
    li $v0, 4
    la $a0, colonText
    syscall
    li $v0, 1
    lw $a0, guesses($t2)
    syscall
    li $v0, 4
    la $a0, arrowText
    syscall
    lw $t3, hints($t2)
    beqz $t3, history_correct
    bltz $t3, history_lower
    la $a0, higherText
    j history_hint
history_lower:
    la $a0, lowerText
    j history_hint
history_correct:
    la $a0, correctText
history_hint:
    li $v0, 4
    syscall
    beqz $t8, history_newline       # marker hidden by the caller
    beqz $t3, history_newline       # correct guess: never a lie
    bne $t0, $t7, history_newline   # not the scheduled lie
    li $v0, 4
    la $a0, lieText
    syscall
history_newline:
    li $v0, 4
    la $a0, newlineText
    syscall
    addiu $t0, $t0, 1
    j history_loop
history_done:
    jr $ra

# unused_guesses (win/loss) -> count
# args: $a0 = 1 if won, 0 if lost
# return: $v0 = max(maxGuesses - guessCount, 0) on a win, 0 on a loss
# Single source of truth for compute_score and the printed breakdown.
unused_guesses:
    move $v0, $zero
    beqz $a0, unused_guesses_done
    lw $t0, maxGuesses
    lw $t1, guessCount
    subu $v0, $t0, $t1
    bgez $v0, unused_guesses_done
    move $v0, $zero
unused_guesses_done:
    jr $ra

# compute_score (win/loss) -> score [int]
# args: $a0 = 1 if won, 0 if lost
# return: $v0 = score (also stored in score)
# lieCaught must already reflect whether the player caught the lie.
compute_score:
    addiu $sp, $sp, -8
    sw $ra, 4($sp)
    sw $s0, 0($sp)
    li $s0, 0
    beqz $a0, compute_score_lie_bonus
    li $s0, WIN_BONUS
    jal unused_guesses              # $a0 is still 1 here
    li $t0, UNUSED_BONUS
    mult $v0, $t0
    mflo $t0
    addu $s0, $s0, $t0
compute_score_lie_bonus:
    lw $t0, lieCaught
    beqz $t0, compute_difficulty_multiplier
    addiu $s0, $s0, LIE_BONUS
compute_difficulty_multiplier:
    lw $t0, difficulty
    mult $s0, $t0
    mflo $v0
    sw $v0, score
    lw $s0, 0($sp)
    lw $ra, 4($sp)
    addiu $sp, $sp, 8
    jr $ra

# end_game (win/loss)
# args: $a0 = 1 if won, 0 if lost
# See the order of steps in the file header.
end_game:
    addiu $sp, $sp, -12
    sw $ra, 8($sp)
    sw $s0, 4($sp)
    sw $s1, 0($sp)
    move $s0, $a0

    move $a0, $s0
    jal print_result                # message + sound

    # Only if the lie question will actually be asked: show the numbered
    # guesses first (marker hidden) so the player can pick a guess number.
    jal lie_reached
    beqz $v0, end_game_ask_lie
    li $a0, 0
    jal print_history

end_game_ask_lie:
    jal call_the_lie                # player answers BEFORE the lie is revealed
    li $a0, 1
    jal print_history               # now it is safe to show the LIE marker

    move $a0, $s0
    jal compute_score               # uses lieCaught set by call_the_lie
    move $s1, $v0

    move $a0, $s0
    jal print_breakdown
    move $a0, $s1
    jal print_total

    lw $s1, 0($sp)
    lw $s0, 4($sp)
    lw $ra, 8($sp)
    addiu $sp, $sp, 12
    jr $ra

# print_result (win/loss)
# args: $a0 = 1 if won, 0 if lost
# Prints the win/lose message and plays SND_WIN or SND_LOSE.
print_result:
    addiu $sp, $sp, -4
    sw $ra, 0($sp)
    beqz $a0, print_result_loss
    li $v0, 4
    la $a0, winText
    syscall
    li $v0, 1
    lw $a0, guessCount
    syscall
    li $v0, 4
    la $a0, winEndText
    syscall
    li $a0, SND_WIN
    jal play_sound
    j print_result_done
print_result_loss:
    li $v0, 4
    la $a0, loseText
    syscall
    li $v0, 1
    lw $a0, secret
    syscall
    li $v0, 4
    la $a0, loseEndText
    syscall
    li $a0, SND_LOSE
    jal play_sound
print_result_done:
    lw $ra, 0($sp)
    addiu $sp, $sp, 4
    jr $ra

# print_breakdown (win/loss)
# args: $a0 = 1 if won, 0 if lost
# Prints the score components; values come from the same sources as
# compute_score (unused_guesses, lieCaught, difficulty).
print_breakdown:
    addiu $sp, $sp, -12
    sw $ra, 8($sp)
    sw $s0, 4($sp)
    sw $s1, 0($sp)
    move $s0, $a0

    # Win bonus
    li $v0, 4
    la $a0, winBonusText
    syscall
    li $a0, 0
    beqz $s0, print_breakdown_win_bonus
    li $a0, WIN_BONUS
print_breakdown_win_bonus:
    li $v0, 1
    syscall
    jal print_newline

    # Unused guesses: n x UNUSED_BONUS = product
    move $a0, $s0
    jal unused_guesses
    move $s1, $v0
    li $v0, 4
    la $a0, unusedText
    syscall
    li $v0, 1
    move $a0, $s1
    syscall
    li $v0, 4
    la $a0, timesText
    syscall
    li $v0, 1
    li $a0, UNUSED_BONUS
    syscall
    li $v0, 4
    la $a0, equalsText
    syscall
    li $t0, UNUSED_BONUS
    mult $s1, $t0
    mflo $a0
    li $v0, 1
    syscall
    jal print_newline

    # Lie bonus
    li $v0, 4
    la $a0, lieBonusText
    syscall
    li $a0, 0
    lw $t0, lieCaught
    beqz $t0, print_breakdown_lie_bonus
    li $a0, LIE_BONUS
print_breakdown_lie_bonus:
    li $v0, 1
    syscall
    jal print_newline

    # Difficulty multiplier
    li $v0, 4
    la $a0, difficultyText
    syscall
    li $v0, 1
    lw $a0, difficulty
    syscall
    lw $t0, difficulty
    li $t1, EASY
    beq $t0, $t1, print_breakdown_easy
    li $t1, HARD
    beq $t0, $t1, print_breakdown_hard
    la $a0, normalText
    j print_breakdown_difficulty
print_breakdown_easy:
    la $a0, easyText
    j print_breakdown_difficulty
print_breakdown_hard:
    la $a0, hardText
print_breakdown_difficulty:
    li $v0, 4
    syscall
    jal print_newline

    lw $s1, 0($sp)
    lw $s0, 4($sp)
    lw $ra, 8($sp)
    addiu $sp, $sp, 12
    jr $ra

# print_total (score)
# args: $a0 = total score
# Prints the total and updates bestScore if it was beaten.
print_total:
    addiu $sp, $sp, -8
    sw $ra, 4($sp)
    sw $s0, 0($sp)
    move $s0, $a0

    li $v0, 4
    la $a0, totalText
    syscall
    li $v0, 1
    move $a0, $s0
    syscall
    jal print_newline

    lw $t0, bestScore
    ble $s0, $t0, print_total_done
    sw $s0, bestScore
    li $v0, 4
    la $a0, newBestText
    syscall
print_total_done:
    lw $s0, 0($sp)
    lw $ra, 4($sp)
    addiu $sp, $sp, 8
    jr $ra

# print_newline ()
# Prints a single newline.
print_newline:
    li $v0, 4
    la $a0, newlineText
    syscall
    jr $ra

