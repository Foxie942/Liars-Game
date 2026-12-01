.include "constants.asm"

# Polish Animations for Liar's Number

.eqv    BG      0x00202020

.eqv N_PIXELS 4096
.eqv N_PIXEL_BYTES 16384

.data
.align 2
seq_blob: .space N_PIXEL_BYTES
blob_has_data: .byte 0

.text
.globl animate_dust_wipe

.eqv WIPE_DELAY_MS
animate_dust_wipe:

	# push registers to the stack
	addiu $sp, $sp, -12
	sw $ra, 8($sp)
	sw $s0, 4($sp)
	sw $s1, 0($sp)

	# load random sequence
	jal random_sequence

	la $s0, seq_blob			# pointer to current pixel index
	li $s1, N_PIXELS			# remaining pixels

animate_dust_wipe_loop:

	blez $s1, animate_dust_wipe_end

	# replace pixel with background color
	lw $a0, 0($s0)				# shuffled pixel index
	li $a1, 1					# rectangle size
	li $a2, BG					# background color
	jal fill_rect_index

	# advance to next pixel
	addiu $s0, $s0, 4
	addiu $s1, $s1, -1

	# sleep every 8 pixels
	andi $t0, $s1, 7
	bnez $t0, animate_dust_wipe_loop

	li $v0, 32
	li $a0, 1
	syscall

	j animate_dust_wipe_loop

animate_dust_wipe_end:

	# restore registers
	lw $s1, 0($sp)
	lw $s0, 4($sp)
	lw $ra, 8($sp)
	addiu $sp, $sp, 12
	jr $ra

# random_sequence
# Stores a random sequence from [0..N_PIXELS) in seq_blob
random_sequence:

	addiu $sp, $sp, -12
	sw $ra, 8($sp)
	sw $s0, 4($sp)
	sw $s1, 0($sp)

	lb $t0, blob_has_data
	bnez $t0, shuffle

	la $t1, seq_blob
	li $t2, 0
	li $t3, N_PIXELS

load_blob_loop:

	sw $t2, 0($t1)
	addiu $t1, $t1, 4
	addiu $t2, $t2, 1

	blt $t2, $t3, load_blob_loop

	li $t0, 1
	sb $t0, blob_has_data

shuffle:

	la $s0, seq_blob
	li $s1, N_PIXELS
	addiu $s1, $s1, -1			# i = N_PIXELS - 1

shuffle_loop:

	blez $s1, shuffle_end

	# Generate random index j in [0..i]
	li $a0, 0
	move $a1, $s1
	jal random_range			# $v0 = j

	# Calculate address of seq_blob[i]
	sll $t0, $s1, 2
	addu $t0, $s0, $t0

	# Calculate address of seq_blob[j]
	sll $t1, $v0, 2
	addu $t1, $s0, $t1

	# Swap seq_blob[i] and seq_blob[j]
	lw $t2, 0($t0)
	lw $t3, 0($t1)

	sw $t3, 0($t0)
	sw $t2, 0($t1)

	# Decrement i
	addiu $s1, $s1, -1
	j shuffle_loop

shuffle_end:

	lw $s1, 0($sp)
	lw $s0, 4($sp)
	lw $ra, 8($sp)
	addiu $sp, $sp, 12
	jr $ra