.include "constants.asm"

# Mathias Lugert
# Creating Main Game Loop
.data
main_higher:  .asciiz "The secret number is HIGHER.\n"
main_lower:   .asciiz "The secret number is LOWER.\n"
main_correct: .asciiz "Correct! You found the secret number!\n"

.text
.globl main

# main: program entry point; runs the title screen, setup, and game rounds
main:
    # ------------------------------------------------
    # INITIAL SETUP
    # ------------------------------------------------
    
    jal title_screen

    jal print_rules
    jal choose_difficulty

    # (The RNG seeds itself on first use; see Random Number Generator.asm)

# ====================================================
# START A NEW ROUND
# ====================================================

round_start:

    # Reset guesses, hints, score, and tracking
    jal reset_game

    # Generate secret number, always in 1..100 (inclusive)
    jal random_generator
    sw $v0, secret

    # Randomly select which guess index will lie
    # lieIndex is zero-based: 0..maxGuesses-1
    jal random_lie_index
    sw $v0, lieIndex

    # Display the grid legend
    jal print_legend

    # Draw the initial grid
    jal redraw_grid


# ====================================================
# MAIN GAME LOOP
# ====================================================

game_loop:

    # Check whether the player has used all guesses
    lw $t0, guessCount
    lw $t1, maxGuesses

    bge $t0, $t1, round_lost

    # Get a valid guess from the player
    jal read_guess

    move $s0, $v0       # Save player's guess

    # Compare guess with secret number
    lw $t0, secret

    beq $s0, $t0, round_won

    # ------------------------------------------------
    # DETERMINE THE TRUTHFUL HINT
    # ------------------------------------------------

    blt $s0, $t0, truthful_higher

    # Guess is greater than secret
    li $s1, -1
    j check_for_lie

truthful_higher:

    # Guess is less than secret
    li $s1, 1


    # ------------------------------------------------
    # CHECK WHETHER THIS GUESS SHOULD BE A LIE
    # ------------------------------------------------

check_for_lie:

    lw $t0, guessCount
    lw $t1, lieIndex

    # If current guess index != lieIndex, tell truth
    bne $t0, $t1, display_hint

    # Reverse the truthful hint
    subu $s1, $zero, $s1

    # Remember that a lie was shown this round (NOT that the player
    # caught it; call_the_lie sets lieCaught for that)
    li $t2, 1
    sw $t2, lieTold


    # ------------------------------------------------
    # DISPLAY THE HINT
    # ------------------------------------------------

display_hint:

    # Positive hint = Higher
    bgtz $s1, display_higher

    # Negative hint = Lower
    li $v0, 4
    la $a0, main_lower
    syscall

    # Sound matches the DISPLAYED hint (after any lie), so it never
    # gives the lie away. play_sound only clobbers $a*, $v0, $t0, $t1;
    # $s0/$s1 (guess, hint) are preserved.
    li $a0, SND_LOWER
    jal play_sound

    j save_guess

display_higher:

    li $v0, 4
    la $a0, main_higher
    syscall

    li $a0, SND_HIGHER
    jal play_sound


    # ------------------------------------------------
    # SAVE GUESS AND UPDATE TRACKING
    # ------------------------------------------------

save_guess:

    # Record guess and its displayed hint
    move $a0, $s0
    move $a1, $s1
    jal record_guess

    # Update numbers ruled out by this hint
    move $a0, $s0
    move $a1, $s1
    jal update_counts

    # Redraw the number grid
    jal redraw_grid

    # Display previous hints
    jal print_round_summary

    # Continue guessing
    j game_loop


# ====================================================
# PLAYER WINS
# ====================================================

round_won:

    li $s1, 0

    li $v0, 4
    la $a0, main_correct
    syscall

    # Record the correct guess
    move $a0, $s0
    move $a1, $s1
    jal record_guess

    # Update counts (correct hint rules out nothing)
    move $a0, $s0
    move $a1, $s1
    jal update_counts

    jal redraw_grid

    # Win animation (needs the final grid and secret, so it runs after
    # the redraw and before the text end screen)
    li $a0, 1
    jal play_end_animation

    # End game with win argument = 1
    # (end_game also runs call_the_lie and scoring)
    li $a0, 1
    jal end_game

    j after_round


# ====================================================
# PLAYER LOSES
# ====================================================

round_lost:

    # Lose animation (the grid is already current from the last guess)
    li $a0, 0
    jal play_end_animation

    # End game with loss argument = 0
    li $a0, 0
    jal end_game


# ====================================================
# ASK WHETHER TO PLAY AGAIN
# ====================================================

after_round:

    # call_the_lie is NOT called here: end_game already calls it before
    # scoring, so calling it again would ask the player twice.

    jal ask_play_again

    # If answer is 0, exit
    beqz $v0, exit_game

    # Otherwise start another round
    j round_start


# ====================================================
# EXIT
# ====================================================

exit_game:

    li $v0, 10
    syscall
