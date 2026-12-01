# Shared constants for Liar's Number.

.eqv EASY 1
.eqv NORMAL 2
.eqv HARD 3
.eqv UNUSED_BONUS 10
.eqv LIE_BONUS 25
.eqv WIN_BONUS 50
.eqv SND_WIN 1          # Replace with shared project sound constants
.eqv SND_LOSE 2
# ID 3 is reserved for an invalid-entry sound (see input.asm comment).
.eqv SND_HIGHER 4       # single high note: hint says "Higher"
.eqv SND_LOWER 5        # single low note: hint says "Lower"

# Valid range for the secret number and for every guess (inclusive).
.eqv MIN_NUMBER 1
.eqv MAX_NUMBER 100

# guesses[] and hints[] hold up to 12 words (Easy = 12 guesses is the cap).
.eqv GUESS_ARRAY_BYTES 48   # 12 * 4
.eqv RULEOUT_BYTES 400      # 100 cells * 4
