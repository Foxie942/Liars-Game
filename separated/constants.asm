# Shared constants for Liar's Number.

.eqv EASY 1
.eqv NORMAL 2
.eqv HARD 3
.eqv UNUSED_BONUS 10
.eqv LIE_BONUS 25
.eqv WIN_BONUS 50
.eqv SND_WIN 1
.eqv SND_LOSE 2
# 3 is left for the invalid entry sound
.eqv SND_HIGHER 4
.eqv SND_LOWER 5

# range of the secret number and guesses
.eqv MIN_NUMBER 1
.eqv MAX_NUMBER 100

# guesses and hints hold up to 12 entries (easy)
.eqv GUESS_ARRAY_BYTES 48   # 12 * 4
.eqv RULEOUT_BYTES 400      # 100 cells * 4
