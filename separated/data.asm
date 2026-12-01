.include "constants.asm"

# Shared data for Liar's Number.

.data
.globl secret, lieIndex, guessCount, maxGuesses, difficulty, guesses, hints
.globl ruleOut, score, lieTold, lieCaught, bestScore
secret: .word 0
lieIndex: .word 0      # zero-based index
guessCount: .word 0
maxGuesses: .word 10
difficulty: .word 2
guesses: .space GUESS_ARRAY_BYTES
hints: .space GUESS_ARRAY_BYTES   # 1 Higher, -1 Lower, 0 Correct
ruleOut: .space RULEOUT_BYTES
score: .word 0
# Two distinct per-round flags (both cleared by reset_game in input.asm):
#   lieTold   = 1 if the game actually showed a false hint this round.
#               Set by the main loop when it reverses a hint.
#   lieCaught = 1 if the player correctly identified the lie afterwards.
#               Set ONLY by call_the_lie (tracking.asm); this is the flag
#               scoring (compute_score / the breakdown) reads.
# lieCaught can only become 1 if lieTold is 1.
lieTold: .word 0
lieCaught: .word 0
bestScore: .word 0
