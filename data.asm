.include "constants.asm"

# Shared data for Liar's Number.

.data
.globl secret, lieIndex, guessCount, maxGuesses, difficulty, guesses, hints
.globl ruleOut, score, lieTold, lieCaught, bestScore
.globl scoreWin, scoreUnusedCount, scoreUnusedPoints, scoreLie, scoreMult
secret: .word 0
lieIndex: .word 0      # zero-based index
guessCount: .word 0
maxGuesses: .word 10
difficulty: .word 2
guesses: .space GUESS_ARRAY_BYTES
hints: .space GUESS_ARRAY_BYTES   # 1 Higher, -1 Lower, 0 Correct
ruleOut: .space RULEOUT_BYTES
score: .word 0
# score parts, set in compute_score and printed by print_breakdown
# score = (scoreWin + scoreUnusedPoints + scoreLie) * scoreMult
scoreWin: .word 0            # win bonus
scoreUnusedCount: .word 0    # unused guesses
scoreUnusedPoints: .word 0   # unused guesses * UNUSED_BONUS
scoreLie: .word 0            # lie bonus
scoreMult: .word 0           # difficulty multiplier
# lieTold: a false hint was shown this round (set in main)
# lieCaught: the player picked the lie correctly (set in call_the_lie)
lieTold: .word 0
lieCaught: .word 0
bestScore: .word 0
