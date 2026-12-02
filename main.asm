.include "constants.asm"

# Mathias Lugert
# Creating Main Game Loop
.data
main_higher:  .asciiz "The secret number is HIGHER.\n"
main_lower:   .asciiz "The secret number is LOWER.\n"
main_correct: .asciiz "Correct! You found the secret number!\n"

.text
.globl main

# main: runs the title screen, setup, and game rounds
main:
    # Initialize the title screen and opening instructions

    jal title_screen

    jal print_rules
    jal choose_difficulty

# Start of a new round

round_start:

    # Reset guesses, hints, score, and tracking
    jal reset_game

    # Generate secret number between 1 and 100
    jal random_generator
    sw $v0, secret

    # Randomly select which guess index will lie
    # lieIndex is zero-based
    jal random_lie_index
    sw $v0, lieIndex

    # Display the grid legend
    jal print_legend

    # Clear the title screen graphics
    #jal clear_display
    jal animate_dust_wipe

    # Delay timing
    li $v0, 32
    li $a0, 800
    syscall

    # Draw the initial grid
    jal redraw_grid


# Main game loop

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

    # Determine the truthful hint

    blt $s0, $t0, truthful_higher

    # Guess is greater than secret
    li $s1, -1
    j check_for_lie

truthful_higher:

    # Guess is less than secret
    li $s1, 1


    # Check whether this guess should be a lie

check_for_lie:

    lw $t0, guessCount
    lw $t1, lieIndex

    # If current guess index != lieIndex, tell truth
    bne $t0, $t1, display_hint

    # Reverse the truthful hint
    subu $s1, $zero, $s1

    # Remember that the lie was used
    li $t2, 1
    sw $t2, lieTold


    # Display the hint

display_hint:

    # Positive hint = Higher
    bgtz $s1, display_higher

    # Negative hint = Lower
    li $v0, 4
    la $a0, main_lower
    syscall

    # Play the sound for the displayed hint
    li $a0, SND_LOWER
    jal play_sound

    j save_guess

display_higher:

    li $v0, 4
    la $a0, main_higher
    syscall

    li $a0, SND_HIGHER
    jal play_sound


    # Save guess and update tracking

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


# Player wins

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

    # Win animation
    li $a0, 1
    jal play_end_animation

    # End game with win argument = 1
    li $a0, 1
    jal end_game

    j after_round


# Player loses

round_lost:

    # Lose animation
    li $a0, 0
    jal play_end_animation

    # End game with loss argument = 0
    li $a0, 0
    jal end_game


# Ask whether to play again

after_round:

    jal ask_play_again

    # If answer is 0, exit
    beqz $v0, exit_game

    # Otherwise start another round
    j round_start


# Exit

exit_game:

    li $v0, 10
    syscall
