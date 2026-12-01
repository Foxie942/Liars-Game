.include "constants.asm"

# Sound module. Requires shared.asm (SND_WIN, SND_LOSE, SND_HIGHER, SND_LOWER).
#
# play_sound: $a0 = SND_WIN, SND_LOSE, SND_HIGHER or SND_LOWER; no return value.
# Unknown IDs are ignored. Uses MARS syscall 33 (MIDI out, waits for the
# note to finish) so notes play one after another. Clobbers $a0-$a3, $v0, $t0.

.text
.globl play_sound

# play_sound ($a0 = sound ID)
# Plays the note(s) for the given ID; see the file header.
play_sound:
    move $t0, $a0               # keep the sound ID; syscalls overwrite $a0
    li $a1, 150                 # note length in ms
    li $a2, 0                   # instrument (piano)
    li $a3, 100                 # volume
    li $v0, 33

    li $t1, SND_WIN
    beq $t0, $t1, sound_win
    li $t1, SND_LOSE
    beq $t0, $t1, sound_lose
    li $t1, SND_HIGHER
    beq $t0, $t1, sound_higher
    li $t1, SND_LOWER
    beq $t0, $t1, sound_lower
    jr $ra                      # unknown ID: do nothing

sound_higher:                   # one high note
    li $a0, 84
    syscall
    jr $ra

sound_lower:                    # one low note
    li $a0, 52
    syscall
    jr $ra

sound_win:                      # rising C - E - G
    li $a0, 72
    syscall
    li $a0, 76
    syscall
    li $a0, 79
    syscall
    jr $ra

sound_lose:                     # falling low notes
    li $a0, 48
    syscall
    li $a0, 43
    syscall
    jr $ra
