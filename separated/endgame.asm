.include "constants.asm"

# Author: Micah Gordon (P6)
# Module: Hint log, end screen, score
#
# print_round_summary: no args
# end_game: $a0 = 1 won / 0 lost
#
# end_game steps:
#   1. print the win or lose message and play the sound
#   2. if a lie was shown, print the numbered guesses without marking the lie
#   3. call_the_lie asks which guess was the lie (sets lieCaught if correct)
#   4. print the history again, now marking the lie
#   5. compute_score, then print the breakdown and total
# The lie is only marked after the player has answered, and the score is
# computed after the question so the lie bonus is included.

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

# print_history ($a0 = 1 to mark the lie, 0 to hide it)
# Prints one line per guess; lieIndex is zero-based.
# A correct guess is never marked as the lie.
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
    beqz $t8, history_newline       # marker hidden
    beqz $t3, history_newline       # correct guess
    bne $t0, $t7, history_newline   # not the lie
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
# return: $v0 = maxGuesses - guessCount on a win (minimum 0), 0 on a loss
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
# Also stores each score part for print_breakdown (see data.asm).
compute_score:
    addiu $sp, $sp, -8
    sw $ra, 4($sp)
    sw $s0, 0($sp)
    move $s0, $a0                   # win flag

    sw $zero, scoreWin
    sw $zero, scoreUnusedCount
    sw $zero, scoreUnusedPoints
    sw $zero, scoreLie

    beqz $s0, compute_score_lie_bonus   # loss: no win or unused points
    li $t0, WIN_BONUS
    sw $t0, scoreWin
    move $a0, $s0
    jal unused_guesses
    sw $v0, scoreUnusedCount
    li $t0, UNUSED_BONUS
    mult $v0, $t0
    mflo $t0
    sw $t0, scoreUnusedPoints
compute_score_lie_bonus:
    lw $t0, lieCaught
    beqz $t0, compute_score_total
    li $t0, LIE_BONUS
    sw $t0, scoreLie
compute_score_total:
    lw $t0, difficulty
    sw $t0, scoreMult
    lw $t1, scoreWin
    lw $t2, scoreUnusedPoints
    lw $t3, scoreLie
    addu $t1, $t1, $t2
    addu $t1, $t1, $t3
    mult $t1, $t0
    mflo $v0
    sw $v0, score
    lw $s0, 0($sp)
    lw $ra, 4($sp)
    addiu $sp, $sp, 8
    jr $ra

# end_game (win/loss)
# args: $a0 = 1 if won, 0 if lost
end_game:
    addiu $sp, $sp, -12
    sw $ra, 8($sp)
    sw $s0, 4($sp)
    sw $s1, 0($sp)
    move $s0, $a0

    # Win or lose message and sound
    move $a0, $s0
    jal print_result

    # If the lie will be asked about, show the guesses without the marker first
    # so the player can pick a guess number
    jal lie_reached
    beqz $v0, end_game_ask_lie
    li $a0, 0
    jal print_history

    # Ask which guess was the lie (skipped if no lie was shown)
end_game_ask_lie:
    jal call_the_lie

    # Print the history again, now marking the lie
    li $a0, 1
    jal print_history

    # Score is computed after the lie question so the lie bonus is included
    move $a0, $s0
    jal compute_score
    move $s1, $v0

    # Print the score breakdown, then the total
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

# print_breakdown: no args
# Prints the score parts stored by compute_score, so call it after.
print_breakdown:
    addiu $sp, $sp, -4
    sw $ra, 0($sp)

    # Win bonus
    li $v0, 4
    la $a0, winBonusText
    syscall
    li $v0, 1
    lw $a0, scoreWin
    syscall
    jal print_newline

    # Unused guesses
    li $v0, 4
    la $a0, unusedText
    syscall
    li $v0, 1
    lw $a0, scoreUnusedCount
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
    li $v0, 1
    lw $a0, scoreUnusedPoints
    syscall
    jal print_newline

    # Lie bonus
    li $v0, 4
    la $a0, lieBonusText
    syscall
    li $v0, 1
    lw $a0, scoreLie
    syscall
    jal print_newline

    # Difficulty multiplier
    li $v0, 4
    la $a0, difficultyText
    syscall
    li $v0, 1
    lw $a0, scoreMult
    syscall
    lw $t0, scoreMult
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

    lw $ra, 0($sp)
    addiu $sp, $sp, 4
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

