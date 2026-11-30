
# bitmap.asm - Liar's Number
# Finley Sullivan (Person 4) - bitmap drawing + title screen
#
# Display: 8x8 units, 512x512, base 0x10008000 ($gp)
#
# clear_display                         fill screen with background gray
# cell_xy      a0=n            v0=x, v1=y   top-left unit of cell n
# unit_addr    a0=x, a1=y      v0=address
# fill_rect    a0=x, a1=y, a2=size, a3=color
# draw_cell    a0=n, a1=color             ignores n outside 1-100 per game rules
# draw_outline a0=n, a1=color             ignores n outside 1-100 per game rules
# title_screen                          draws title, waits for Enter to start the game
# draw_glyph   a0=glyph addr, a1=x, a2=y, a3=color  (scale in glyph_scale)

        .eqv    BASE    0x10008000
        .eqv    BG      0x00202020

        .data
glyph_scale:    .word   2

# 5x7 letters, one word per row
glyph_L:  .word 0x10, 0x10, 0x10, 0x10, 0x10, 0x10, 0x1F
glyph_I:  .word 0x1F, 0x04, 0x04, 0x04, 0x04, 0x04, 0x1F
glyph_A:  .word 0x0E, 0x11, 0x11, 0x1F, 0x11, 0x11, 0x11
glyph_R:  .word 0x1E, 0x11, 0x11, 0x1E, 0x14, 0x12, 0x11
glyph_Q:  .word 0x0E, 0x11, 0x01, 0x02, 0x04, 0x00, 0x04

letters:        .word   glyph_L, glyph_I, glyph_A, glyph_R
border_colors:  .word   0x0033CC33, 0x00FFCC00, 0x00FF6600, 0x00CC0000
row_colors:     .word   0x0033CC33, 0x0033CC33, 0x00FFCC00, 0x00606060, 0x0033CC33
                .word   0x00FFCC00, 0x00FF6600, 0x00CC0000, 0x00606060, 0x00FFCC00
prompt:         .asciiz "\n=== LIAR'S NUMBER ===\nPress Enter to start\n"

        .text
        .globl  clear_display, cell_xy, unit_addr, fill_rect
        .globl  draw_cell, draw_outline, title_screen, draw_glyph

clear_display:
        li      $t0, BASE
        li      $t1, 4096
        li      $t2, BG
cd_loop:
        sw      $t2, 0($t0)
        addi    $t0, $t0, 4
        addi    $t1, $t1, -1
        bnez    $t1, cd_loop
        jr      $ra

# x = 2 + col*6, y = 2 + row*6
cell_xy:
        addi    $t0, $a0, -1
        li      $t1, 10
        div     $t0, $t1
        mflo    $t2             # row
        mfhi    $t3             # col
        li      $t1, 6
        mul     $t3, $t3, $t1
        mul     $t2, $t2, $t1
        addi    $v0, $t3, 2
        addi    $v1, $t2, 2
        jr      $ra

# BASE + (y*64 + x)*4
unit_addr:
        sll     $v0, $a1, 6
        add     $v0, $v0, $a0
        sll     $v0, $v0, 2
        li      $t0, BASE
        add     $v0, $v0, $t0
        jr      $ra

fill_rect:
        li      $t3, BASE
        li      $t0, 0          # row
fr_row:
        bge     $t0, $a2, fr_done
        add     $t1, $a1, $t0
        sll     $t1, $t1, 6
        add     $t1, $t1, $a0
        sll     $t1, $t1, 2
        add     $t1, $t1, $t3
        li      $t2, 0          # col
fr_col:
        bge     $t2, $a2, fr_next
        sw      $a3, 0($t1)
        addi    $t1, $t1, 4
        addi    $t2, $t2, 1
        j       fr_col
fr_next:
        addi    $t0, $t0, 1
        j       fr_row
fr_done:
        jr      $ra

draw_cell:
        addi    $sp, $sp, -8
        sw      $ra, 4($sp)
        sw      $s0, 0($sp)
        blt     $a0, 1, dc_ret
        bgt     $a0, 100, dc_ret
        move    $s0, $a1
        jal     cell_xy
        move    $a0, $v0
        move    $a1, $v1
        li      $a2, 5
        move    $a3, $s0
        jal     fill_rect
dc_ret:
        lw      $s0, 0($sp)
        lw      $ra, 4($sp)
        addi    $sp, $sp, 8
        jr      $ra

# top = A+4k, bottom = A+1024+4k, left = A+256k, right = A+16+256k
draw_outline:
        addi    $sp, $sp, -8
        sw      $ra, 4($sp)
        sw      $s0, 0($sp)
        blt     $a0, 1, do_ret
        bgt     $a0, 100, do_ret
        move    $s0, $a1
        jal     cell_xy
        move    $a0, $v0
        move    $a1, $v1
        jal     unit_addr
        move    $t1, $v0
        move    $t2, $v0
        li      $t0, 0
do_loop:
        sw      $s0, 0($t1)
        sw      $s0, 1024($t1)
        sw      $s0, 0($t2)
        sw      $s0, 16($t2)
        addi    $t1, $t1, 4
        addi    $t2, $t2, 256
        addi    $t0, $t0, 1
        blt     $t0, 5, do_loop
do_ret:
        lw      $s0, 0($sp)
        lw      $ra, 4($sp)
        addi    $sp, $sp, 8
        jr      $ra

title_screen:
        addi    $sp, $sp, -16
        sw      $ra, 12($sp)
        sw      $s0, 8($sp)
        sw      $s1, 4($sp)
        sw      $s2, 0($sp)

        jal     clear_display

        # border, 2x2 blocks cycling through 4 colors
        li      $s0, 0
ts_border:
        andi    $t0, $s0, 3
        sll     $t0, $t0, 2
        la      $t1, border_colors
        add     $t1, $t1, $t0
        lw      $s1, 0($t1)
        sll     $s2, $s0, 1

        move    $a0, $s2
        li      $a1, 0
        li      $a2, 2
        move    $a3, $s1
        jal     fill_rect
        move    $a0, $s2
        li      $a1, 62
        li      $a2, 2
        move    $a3, $s1
        jal     fill_rect
        li      $a0, 0
        move    $a1, $s2
        li      $a2, 2
        move    $a3, $s1
        jal     fill_rect
        li      $a0, 62
        move    $a1, $s2
        li      $a2, 2
        move    $a3, $s1
        jal     fill_rect

        addi    $s0, $s0, 1
        blt     $s0, 32, ts_border

        # LIAR, shadow then letter
        li      $t0, 2
        sw      $t0, glyph_scale
        la      $s0, letters
        li      $s1, 0
ts_letter:
        li      $t0, 12
        mul     $s2, $s1, $t0
        addi    $s2, $s2, 9

        lw      $a0, 0($s0)
        addi    $a1, $s2, 1
        li      $a2, 9
        li      $a3, 0x00805000
        jal     draw_glyph
        lw      $a0, 0($s0)
        move    $a1, $s2
        li      $a2, 8
        li      $a3, 0x00FFCC00
        jal     draw_glyph

        addi    $s0, $s0, 4
        addi    $s1, $s1, 1
        blt     $s1, 4, ts_letter

        # ?
        li      $t0, 3
        sw      $t0, glyph_scale
        la      $a0, glyph_Q
        li      $a1, 26
        li      $a2, 28
        li      $a3, 0x000066FF
        jal     draw_glyph
        la      $a0, glyph_Q
        li      $a1, 25
        li      $a2, 27
        li      $a3, 0x0000FFFF
        jal     draw_glyph

        # row of sample cells
        la      $s0, row_colors
        li      $s1, 0
ts_cell:
        sll     $a0, $s1, 2
        addi    $a0, $a0, 12
        li      $a1, 52
        li      $a2, 3
        lw      $a3, 0($s0)
        jal     fill_rect
        addi    $s0, $s0, 4
        addi    $s1, $s1, 1
        blt     $s1, 10, ts_cell

        li      $v0, 4
        la      $a0, prompt
        syscall
ts_wait:
        li      $v0, 12
        syscall
        bne     $v0, 10, ts_wait

        lw      $s2, 0($sp)
        lw      $s1, 4($sp)
        lw      $s0, 8($sp)
        lw      $ra, 12($sp)
        addi    $sp, $sp, 16
        jr      $ra

draw_glyph:
        addi    $sp, $sp, -36
        sw      $ra, 32($sp)
        sw      $s0, 28($sp)
        sw      $s1, 24($sp)
        sw      $s2, 20($sp)
        sw      $s3, 16($sp)
        sw      $s4, 12($sp)
        sw      $s5, 8($sp)
        sw      $s6, 4($sp)
        sw      $s7, 0($sp)

        move    $s0, $a0        # row ptr
        move    $s7, $a1        # start x
        move    $s5, $a2        # y
        move    $s6, $a3        # color
        li      $s1, 7
dg_row:
        lw      $s2, 0($s0)
        li      $s3, 0x10       # mask
        move    $s4, $s7
dg_col:
        and     $t0, $s2, $s3
        beqz    $t0, dg_skip
        move    $a0, $s4
        move    $a1, $s5
        lw      $a2, glyph_scale
        move    $a3, $s6
        jal     fill_rect
dg_skip:
        lw      $t0, glyph_scale
        add     $s4, $s4, $t0
        srl     $s3, $s3, 1
        bnez    $s3, dg_col

        lw      $t0, glyph_scale
        add     $s5, $s5, $t0
        addi    $s0, $s0, 4
        addi    $s1, $s1, -1
        bnez    $s1, dg_row

        lw      $s7, 0($sp)
        lw      $s6, 4($sp)
        lw      $s5, 8($sp)
        lw      $s4, 12($sp)
        lw      $s3, 16($sp)
        lw      $s2, 20($sp)
        lw      $s1, 24($sp)
        lw      $s0, 28($sp)
        lw      $ra, 32($sp)
        addi    $sp, $sp, 36
        jr      $ra

# Name: Manav Patel (Person 5)
# Module: Colors, Grid Redraw, and Animations

# color_for: $a0 = number, $v0 = color
# redraw_grid: no input or output
# print_legend: no input or output
# play_end_animation: $a0 = 1 win, 0 lose

.text
.globl color_for
.globl redraw_grid
.globl print_legend
.globl play_end_animation

color_for:
    addi $sp, $sp, -8
    sw $ra, 4($sp)
    sw $s0, 0($sp)

    move $s0, $a0

    jal is_guessed
    bne $v0, $zero, gray

    la $t0, ruleOut
    addi $t1, $s0, -1
    sll $t1, $t1, 2
    add $t0, $t0, $t1
    lw $t2, 0($t0)

    beq $t2, $zero, green

    li $t3, 1
    beq $t2, $t3, yellow

    li $t3, 2
    beq $t2, $t3, orange

    li $v0, 0x00CC0000
    j color_done

gray:
    li $v0, 0x00606060
    j color_done

green:
    li $v0, 0x0033CC33
    j color_done

yellow:
    li $v0, 0x00FFCC00
    j color_done

orange:
    li $v0, 0x00FF6600

color_done:
    lw $s0, 0($sp)
    lw $ra, 4($sp)
    addi $sp, $sp, 8
    jr $ra


redraw_grid:
    addi $sp, $sp, -12
    sw $ra, 8($sp)
    sw $s0, 4($sp)
    sw $s1, 0($sp)

    li $s0, 1

grid_loop:
    bgt $s0, 100, grid_done

    move $a0, $s0
    jal color_for

    move $s1, $v0

    move $a0, $s0
    move $a1, $s1
    jal draw_cell

    addi $s0, $s0, 1
    j grid_loop

grid_done:
    lw $t0, guessCount
    beq $t0, $zero, redraw_done

    addi $t0, $t0, -1
    sll $t0, $t0, 2

    la $t1, guesses
    add $t1, $t1, $t0
    lw $a0, 0($t1)

    li $a1, 0x000066FF
    jal draw_outline

redraw_done:
    lw $s1, 0($sp)
    lw $s0, 4($sp)
    lw $ra, 8($sp)
    addi $sp, $sp, 12
    jr $ra

.data
legend_text: .asciiz "\nGrid Color Legend:\nGray: Already guessed\nGreen: No hints rule it out\nYellow: One hint rules it out\nOrange: Two hints rule it out\nRed: Three or more hints rule it out\nBlue outline: Last guess\n"

.text
print_legend:
    li $v0, 4
    la $a0, legend_text
    syscall
    jr $ra
    
    
# play_end_animation

play_end_animation:
    addi $sp, $sp, -20
    sw $ra, 16($sp)
    sw $s0, 12($sp)
    sw $s1, 8($sp)
    sw $s2, 4($sp)
    sw $s3, 0($sp)

    beq $a0, $zero, anim_lose

anim_win:
    lw $s0, secret
    li $s1, 4

win_flash:
    move $a0, $s0
    li $a1, 0x0000FFFF
    jal draw_cell

    li $v0, 32
    li $a0, 150
    syscall

    move $a0, $s0
    li $a1, 0x00FFFFFF
    jal draw_cell

    li $v0, 32
    li $a0, 150
    syscall

    addi $s1, $s1, -1
    bgtz $s1, win_flash

    move $a0, $s0
    li $a1, 0x0000FFFF
    jal draw_cell

    li $s2, 1

win_wave:
    bgt $s2, 100, anim_done

    move $a0, $s2
    jal color_for

    li $t0, 0x0033CC33
    beq $v0, $t0, wave_draw

    li $t0, 0x00FFCC00
    bne $v0, $t0, wave_next

wave_draw:
    move $a0, $s2
    li $a1, 0x0033CC33
    jal draw_cell

    li $v0, 32
    li $a0, 20
    syscall

wave_next:
    addi $s2, $s2, 1
    j win_wave

anim_lose:
    li $s2, 1
    li $s3, 0

lose_loop:
    bgt $s2, 100, lose_reveal

    move $a0, $s2
    li $a1, 0x00CC0000
    jal draw_cell

    addi $s3, $s3, 1
    li $t0, 10
    bne $s3, $t0, lose_next

    li $s3, 0

    li $v0, 32
    li $a0, 80
    syscall

lose_next:
    addi $s2, $s2, 1
    j lose_loop

lose_reveal:
    lw $a0, secret
    li $a1, 0x0000FFFF
    jal draw_cell

anim_done:
    lw $s3, 0($sp)
    lw $s2, 4($sp)
    lw $s1, 8($sp)
    lw $s0, 12($sp)
    lw $ra, 16($sp)
    addi $sp, $sp, 20
    jr $ra
# Author: Micah Gordon (P6)
# Module: Hint log, end screen, score
# Assemble with MARS. Set TEST_MODE to 0 for project integration.

.eqv EASY 1
.eqv NORMAL 2
.eqv HARD 3
.eqv UNUSED_BONUS 10
.eqv LIE_BONUS 25
.eqv WIN_BONUS 50
.eqv SND_WIN 1          # Replace with shared project sound constants
.eqv SND_LOSE 2
.eqv TEST_MODE 1       # 1 = standalone tests; 0 = integrated module

.data
.globl secret, lieIndex, guessCount, maxGuesses, difficulty, guesses, hints
.globl ruleOut, score, lieCalled, bestScore
secret: .word 0
lieIndex: .word 0      # zero-based index
 guessCount: .word 0
maxGuesses: .word 10
difficulty: .word 2
 guesses: .space 48
hints: .space 48       # 1 Higher, -1 Lower, 0 Correct
ruleOut: .space 400
score: .word 0
lieCalled: .word 0
bestScore: .word 0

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
testOneText: .asciiz "\n--- Test 1: lieIndex = 2 ---\n"
testTwoText: .asciiz "\n--- Test 2: lieIndex = 9 ---\n"

.text
.globl print_round_summary, print_history, compute_score, end_game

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

# print_history ()
# Prints one line per guess; lieIndex is zero-based.
print_history:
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
    bne $t0, $t7, history_newline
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

# compute_score (win/loss) -> score [int]
# args: $a0 = 1 if won, 0 if lost
# return: $v0 = score
compute_score:
    li $t7, 0
    lw $t0, difficulty
    lw $t1, maxGuesses
    lw $t2, guessCount
    lw $t3, lieCalled
    beqz $a0, compute_score_lie_bonus
    subu $t5, $t1, $t2
    bgez $t5, compute_score_unused_valid
    move $t5, $zero
compute_score_unused_valid:
    li $t6, UNUSED_BONUS
    mult $t6, $t5
    mflo $t7
    addiu $t7, $t7, WIN_BONUS
compute_score_lie_bonus:
    beqz $t3, compute_difficulty_multiplier
    addiu $t7, $t7, LIE_BONUS
compute_difficulty_multiplier:
    mult $t7, $t0
    mflo $v0
    sw $v0, score
    jr $ra

# end_game (win/loss)
# args: $a0 = 1 if won, 0 if lost
# Calls play_sound with SND_WIN or SND_LOSE.
end_game:
    addiu $sp, $sp, -12
    sw $ra, 8($sp)
    sw $s0, 4($sp)
    sw $s1, 0($sp)
    move $s0, $a0
    beqz $s0, end_game_loss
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
    jal end_game_history
    j after_round
end_game_loss:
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
end_game_history:
    
    # Mathias Lugert
    # Modified code in end_game_history to display graphis after win/lose
    # Play win or lose animation
    # $s0 = 1 for win, 0 for loss
    move $a0, $s0
    jal play_end_animation

    # Print guess history
    jal print_history

    # Calculate score
    move $a0, $s0
    jal compute_score
    move $s1, $v0

    li $v0, 4
    la $a0, winBonusText
    syscall
    li $a0, 0
    beqz $s0, end_game_print_win_bonus
    li $a0, WIN_BONUS
end_game_print_win_bonus:
    li $v0, 1
    syscall
    jal print_newline

    li $v0, 4
    la $a0, unusedText
    syscall
    li $t0, 0
    beqz $s0, end_game_unused_count
    lw $t0, maxGuesses
    lw $t1, guessCount
    subu $t0, $t0, $t1
    bgez $t0, end_game_unused_count
    move $t0, $zero
end_game_unused_count:
    move $a0, $t0
    li $v0, 1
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
    lw $t0, maxGuesses
    lw $t1, guessCount
    subu $t0, $t0, $t1
    bgez $t0, end_game_unused_nonnegative
    move $t0, $zero
end_game_unused_nonnegative:
    bnez $s0, end_game_unused_product
    move $t0, $zero
end_game_unused_product:
    li $t1, UNUSED_BONUS
    mult $t0, $t1
    mflo $a0
    li $v0, 1
    syscall
    jal print_newline

    li $v0, 4
    la $a0, lieBonusText
    syscall
    li $a0, 0
    lw $t0, lieCalled
    beqz $t0, end_game_print_lie_bonus
    li $a0, LIE_BONUS
end_game_print_lie_bonus:
    li $v0, 1
    syscall
    jal print_newline

    li $v0, 4
    la $a0, difficultyText
    syscall
    li $v0, 1
    lw $a0, difficulty
    syscall
    lw $t0, difficulty
    li $t1, EASY
    beq $t0, $t1, end_game_easy
    li $t1, HARD
    beq $t0, $t1, end_game_hard
    la $a0, normalText
    j end_game_print_difficulty
end_game_easy:
    la $a0, easyText
    j end_game_print_difficulty
end_game_hard:
    la $a0, hardText
end_game_print_difficulty:
    li $v0, 4
    syscall
    jal print_newline

    li $v0, 4
    la $a0, totalText
    syscall
    li $v0, 1
    move $a0, $s1
    syscall
    jal print_newline

    lw $t0, bestScore
    ble $s1, $t0, end_game_done
    sw $s1, bestScore
    li $v0, 4
    la $a0, newBestText
    syscall
end_game_done:
    lw $s1, 0($sp)
    lw $s0, 4($sp)
    lw $ra, 8($sp)
    addiu $sp, $sp, 12
    jr $ra

print_newline:
    li $v0, 4
    la $a0, newlineText
    syscall
    jr $ra



# Standalone no-op substitute for the shared sound routine.
play_sound:
    jr $ra
# ================================================================
# END FILE: endgame.asm
# ================================================================


# ================================================================
# BEGIN FILE: input.asm
# ================================================================

# Liar's Number - Person 7 (Input, Menus, Replay)
# File: input.asm
# Author: Kalan Sims
# Designed to integrate with the uploaded group source as of Nov 18, 2026.
#
# SHARED DATA (defined by Person 6's endgame.asm in the current upload):
#   guessCount, maxGuesses, difficulty, guesses, hints, ruleOut,
#   score, lieCalled

#
# Public procedures (called by Person 1's main loop):
#   print_rules:        input none; output none
#   read_guess:         input none; $v0 = valid, new number (1..100)
#   choose_difficulty:  input none; updates difficulty and maxGuesses
#   ask_play_again:     input none; $v0 = 1 (yes) or 0 (no)
#   reset_game:         input none; clears round state, not secret/lieIndex
#
# Integration note: Person 1 must call record_guess AFTER read_guess
# returns; read_guess intentionally does not increment guessCount.
#

.data
p7_title:       .asciiz "\n=== LIAR'S NUMBER ===\n"
p7_rule1:       .asciiz "Guess the secret number between 1 and 100.\n"
p7_rule2:       .asciiz "Easy: 12 guesses; Normal: 10; Hard: 7.\n"
p7_rule3:       .asciiz "After a wrong guess, the computer says Higher or Lower.\n"
p7_rule4:       .asciiz "One scheduled hint may be a lie; correct guesses are never lies.\n"
p7_rule5:       .asciiz "Use the color grid and hint history to find contradictions.\n"
p7_rule6:       .asciiz "Win quickly and call the lie to earn bonus points.\n"
p7_rule7:       .asciiz "Invalid or repeated guesses do not use an attempt.\n\n"
p7_guess_a:     .asciiz "Guess "
p7_guess_b:     .asciiz " of "
p7_guess_c:     .asciiz ": "
p7_invalid:     .asciiz "Invalid entry. Enter a whole number from 1 to 100.\n"
p7_duplicate:   .asciiz "You've already guessed that number. Try again.\n"
p7_again:       .asciiz "Play again? (1 = yes, 0 = no): "
p7_again_bad:   .asciiz "Please enter only 1 or 0.\n"
p7_diff_menu:   .asciiz "\nChoose difficulty:\n1) Easy (12 guesses)\n2) Normal (10 guesses)\n3) Hard (7 guesses)\nSelection: "
p7_diff_bad:    .asciiz "Please enter 1, 2, or 3.\n"
p7_input_line:  .space 64

.text
.globl print_rules
.globl read_guess
.globl ask_play_again
.globl reset_game
.globl choose_difficulty

# ------------------------------------------------------------------
# print_rules(): no arguments; no return value.
# ------------------------------------------------------------------
print_rules:
    li   $v0, 4
    la   $a0, p7_title
    syscall
    la   $a0, p7_rule1
    syscall
    la   $a0, p7_rule2
    syscall
    la   $a0, p7_rule3
    syscall
    la   $a0, p7_rule4
    syscall
    la   $a0, p7_rule5
    syscall
    la   $a0, p7_rule6
    syscall
    la   $a0, p7_rule7
    syscall
    jr   $ra

# ------------------------------------------------------------------
# read_guess(): $v0 returns a valid guess not already recorded.
# Does not modify guessCount; Person 3's record_guess does that.
# ------------------------------------------------------------------
read_guess:
    addiu $sp, $sp, -8
    sw    $s0, 0($sp)
    sw    $ra, 4($sp)
p7_guess_loop:
    li    $v0, 4
    la    $a0, p7_guess_a
    syscall
    lw    $a0, guessCount
    addiu $a0, $a0, 1
    li    $v0, 1
    syscall
    li    $v0, 4
    la    $a0, p7_guess_b
    syscall
    lw    $a0, maxGuesses
    li    $v0, 1
    syscall
    li    $v0, 4
    la    $a0, p7_guess_c
    syscall

    jal   p7_read_int_line      # $v0 = parsed integer, $v1 = valid flag
    beq   $v1, $zero, p7_bad_guess
    move  $s0, $v0
    slti  $t0, $s0, 1
    bne   $t0, $zero, p7_bad_guess
    slti  $t0, $s0, 101
    beq   $t0, $zero, p7_bad_guess

    move  $a0, $s0
    jal   p7_was_guessed       # uses the same guesses/guessCount as P3
    bne   $v0, $zero, p7_repeat_guess

    move  $v0, $s0
    lw    $s0, 0($sp)
    lw    $ra, 4($sp)
    addiu $sp, $sp, 8
    jr    $ra

p7_bad_guess:
    li    $v0, 4
    la    $a0, p7_invalid
    syscall
    jal   p7_invalid_sound
    j     p7_guess_loop

p7_repeat_guess:
    li    $v0, 4
    la    $a0, p7_duplicate
    syscall
    jal   p7_invalid_sound
    j     p7_guess_loop

# ------------------------------------------------------------------
# p7_was_guessed($a0=number): $v0=1 if the guess appears in
# guesses[0..guessCount-1]; otherwise $v0=0.
# Local helper avoids a missing label while tracking.asm is unfinished.
# ------------------------------------------------------------------
p7_was_guessed:
    la    $t0, guesses
    lw    $t1, guessCount
    move  $v0, $zero
p7_check_repeated:
    blez  $t1, p7_duplicate_done
    lw    $t2, 0($t0)
    beq   $t2, $a0, p7_duplicate_found
    addiu $t0, $t0, 4
    addiu $t1, $t1, -1
    j     p7_check_repeated
p7_duplicate_found:
    li    $v0, 1
p7_duplicate_done:
    jr    $ra

# ------------------------------------------------------------------
# ask_play_again(): $v0=1 (yes) or 0 (no). Invalid input repeats.
# ------------------------------------------------------------------
ask_play_again:
    addiu $sp, $sp, -4
    sw    $ra, 0($sp)
p7_replay_loop:
    li    $v0, 4
    la    $a0, p7_again
    syscall
    jal   p7_read_int_line
    beq   $v1, $zero, p7_replay_invalid
    beq   $v0, $zero, p7_replay_done
    li    $t0, 1
    beq   $v0, $t0, p7_replay_done
p7_replay_invalid:
    li    $v0, 4
    la    $a0, p7_again_bad
    syscall
    j     p7_replay_loop
p7_replay_done:
    lw    $ra, 0($sp)
    addiu $sp, $sp, 4
    jr    $ra

# ------------------------------------------------------------------
# reset_game(): resets round state only. Person 2's initialization
# generates a new secret number and lieIndex for the next round.
# ------------------------------------------------------------------
reset_game:
    sw    $zero, guessCount
    sw    $zero, score
    sw    $zero, lieCalled

    la    $t0, guesses
    la    $t1, hints
    li    $t2, 12
p7_reset_guess_loop:
    sw    $zero, 0($t0)
    sw    $zero, 0($t1)
    addiu $t0, $t0, 4
    addiu $t1, $t1, 4
    addiu $t2, $t2, -1
    bgtz  $t2, p7_reset_guess_loop

    la    $t0, ruleOut
    li    $t2, 100
p7_reset_ruleout_loop:
    sw    $zero, 0($t0)
    addiu $t0, $t0, 4
    addiu $t2, $t2, -1
    bgtz  $t2, p7_reset_ruleout_loop
    jr    $ra

# ------------------------------------------------------------------
# choose_difficulty(): sets globals difficulty and maxGuesses.
# Easy=1/12, Normal=2/10, Hard=3/7. Reject other inputs.
# ------------------------------------------------------------------
choose_difficulty:
    addiu $sp, $sp, -4
    sw    $ra, 0($sp)
p7_difficulty_loop:
    li    $v0, 4
    la    $a0, p7_diff_menu
    syscall
    jal   p7_read_int_line
    beq   $v1, $zero, p7_difficulty_invalid
    li    $t0, 1
    beq   $v0, $t0, p7_easy
    li    $t0, 2
    beq   $v0, $t0, p7_normal
    li    $t0, 3
    beq   $v0, $t0, p7_hard
p7_difficulty_invalid:
    li    $v0, 4
    la    $a0, p7_diff_bad
    syscall
    j     p7_difficulty_loop
p7_easy:
    li    $t0, 1
    sw    $t0, difficulty
    li    $t0, 12
    sw    $t0, maxGuesses
    j     p7_difficulty_done
p7_normal:
    li    $t0, 2
    sw    $t0, difficulty
    li    $t0, 10
    sw    $t0, maxGuesses
    j     p7_difficulty_done
p7_hard:
    li    $t0, 3
    sw    $t0, difficulty
    li    $t0, 7
    sw    $t0, maxGuesses
p7_difficulty_done:
    lw    $ra, 0($sp)
    addiu $sp, $sp, 4
    jr    $ra

# ------------------------------------------------------------------
# p7_read_int_line(): MARS syscall 8 reads a line as a string.
# Returns $v0=parsed integer and $v1=1 for an integer-only entry;
# otherwise $v1=0. Accepts an optional leading + or -.
# Rejects extremely large numbers before arithmetic can overflow.
# ------------------------------------------------------------------
p7_read_int_line:
    li    $v0, 8
    la    $a0, p7_input_line
    li    $a1, 64
    syscall

    la    $t0, p7_input_line
    move  $t1, $zero          # accumulated absolute value
    move  $t2, $zero          # 1 when negative
    move  $t3, $zero          # count of digits
    lbu   $t4, 0($t0)
    li    $t5, 45             # '-'
    bne   $t4, $t5, p7_test_plus
    li    $t2, 1
    addiu $t0, $t0, 1
    j     p7_parse_loop
p7_test_plus:
    li    $t5, 43             # '+'
    bne   $t4, $t5, p7_parse_loop
    addiu $t0, $t0, 1
p7_parse_loop:
    lbu   $t4, 0($t0)
    beq   $t4, $zero, p7_parse_end
    li    $t5, 10             # newline
    beq   $t4, $t5, p7_parse_end
    li    $t5, 13             # carriage return
    beq   $t4, $t5, p7_parse_end

    slti  $t6, $t4, 48        # must be ASCII 0..9
    bne   $t6, $zero, p7_parse_invalid
    slti  $t6, $t4, 58
    beq   $t6, $zero, p7_parse_invalid

    slti  $t6, $t1, 1001      # prevent overflow on huge input
    beq   $t6, $zero, p7_parse_invalid
    sll   $t7, $t1, 3
    sll   $t8, $t1, 1
    addu  $t1, $t7, $t8       # number = number * 10
    addiu $t4, $t4, -48
    addu  $t1, $t1, $t4
    addiu $t3, $t3, 1
    addiu $t0, $t0, 1
    j     p7_parse_loop
p7_parse_end:
    beq   $t3, $zero, p7_parse_invalid
    beq   $t2, $zero, p7_parse_ok
    subu  $t1, $zero, $t1
p7_parse_ok:
    move  $v0, $t1
    li    $v1, 1
    jr    $ra
p7_parse_invalid:
    move  $v0, $zero
    move  $v1, $zero
    jr    $ra

# ------------------------------------------------------------------
# p7_invalid_sound(): MARS syscall 31 MIDI beep for invalid entry.
# The group may later replace this with Person 2's play_sound(3).
# ------------------------------------------------------------------
p7_invalid_sound:
    li    $a0, 40             # pitch
    li    $a1, 100            # milliseconds
    li    $a2, 80             # instrument
    li    $a3, 100            # volume
    li    $v0, 31
    syscall
    jr    $ra
# ------------------------------------------------------------------
# Random number generator

.text
.globl random_generator

random_generator:
li $v0, 30
syscall

move $a1, $a0
li $a0, 0
li $v0, 40
syscall #Generates seed

li $a0, 1
li $a1, 101
li $v0, 42
syscall #Generates random int
# tracking.asm - Person 3 - Trinity Stamps 
# Hink tracking and rule out for Liar's Number Game 

        .text
        .globl record_guess, update_counts, is_guessed, count_possible, call_the_lie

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
call_the_lie:
        lw   $t0, lieIndex          # which guess was the lie (0-based)
        lw   $t1, guessCount
        bge  $t0, $t1, cl_never     # game ended before the lie round

        la   $t2, hints             # was the lie-round guess correct?
        sll  $t3, $t0, 2
        add  $t2, $t2, $t3
        lw   $t2, 0($t2)
        beq  $t2, $zero, cl_never   # won on that guess: no lie happened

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
        sw   $t2, lieCalled
        li   $v0, 4
        la   $a0, cl_yes
        syscall
        jr   $ra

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
        jr   $ra

cl_never:
        li   $v0, 4
        la   $a0, cl_none
        syscall
        jr   $ra
# Mathias Lugert
# Creating Main Game Loop
.data
main_higher:  .asciiz "The secret number is HIGHER.\n"
main_lower:   .asciiz "The secret number is LOWER.\n"
main_correct: .asciiz "Correct! You found the secret number!\n"

.text
.globl main

main:
    # ------------------------------------------------
    # INITIAL SETUP
    # ------------------------------------------------
    
    jal title_screen

    jal print_rules
    jal choose_difficulty

    # Seed the random number generator once
    li $v0, 30
    syscall

    move $a1, $a0
    li $a0, 0
    li $v0, 40
    syscall

# ====================================================
# START A NEW ROUND
# ====================================================

round_start:

    # Reset guesses, hints, score, and tracking
    jal reset_game

    # Generate secret number between 1 and 100
    li $a0, 1
    li $a1, 101
    li $v0, 42
    syscall

    sw $a0, secret

    # Randomly select which guess index will lie
    # lieIndex is zero-based
    li $a0, 0
    lw $a1, maxGuesses
    li $v0, 42
    syscall

    sw $a0, lieIndex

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

    # Remember that the lie was used
    li $t2, 1
    sw $t2, lieCalled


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

    j save_guess

display_higher:

    li $v0, 4
    la $a0, main_higher
    syscall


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

    # End game with win argument = 1
    li $a0, 1
    jal end_game

    j after_round


# ====================================================
# PLAYER LOSES
# ====================================================

round_lost:

    # End game with loss argument = 0
    li $a0, 0
    jal end_game


# ====================================================
# ASK WHETHER TO PLAY AGAIN
# ====================================================

after_round:

    jal call_the_lie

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
