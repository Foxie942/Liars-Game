.include "constants.asm"

# Sound module
#
# play_sound: $a0 = SND_WIN, SND_LOSE, SND_HIGHER or SND_LOWER
# Unknown IDs are ignored. Uses syscall 33 so each note finishes before the next.

.text
.globl play_sound

# play_sound: $a0 = sound ID
play_sound:
    move $t0, $a0               # keep the ID, the syscall overwrites $a0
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
    jr $ra                      # unknown ID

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
