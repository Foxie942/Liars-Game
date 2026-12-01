# Liars-Game
A game that generates a random number and the user must guess the number while given hints from the computer.\
There are three difficulty settings: easy, medium and hard. With an increase in difficulty correlating to the number of guesses the player gets. The player must\ pick a number 1-100, after which, they are given a response of either higher or lower(or correct if they guesses the correct number), however, throughout the game,\ one of these hints will be false, and it is up to the player to discern which hints are true and which one is a lie.\

Starting Game:\
-Open the file liars_game in MARS\
-Select "Settings" and toggle "Initialize Program Counter to global 'main' if defined" on.\
-Set up the Bitmap display by clicking on "Tools" and "Bitmap Display", configure the settings to Unit Width = 8, Unit Height = 8, Display Width = 512, Display        Height = 512, and the Base Address as 0x1001000($gp). Press "Connect to MIPS" and leave the display open.\
-Click "Run" and "Assemble", then the green play button. The Title Screen should display. Follow the instructions in the console to play the game.\
End Game:\
-After completing the game, the data from the game will display and you will get a prompt asking to play again. BEFORE you disconnect from Bitmap to MIPS, please press "0" to quit, otherwise MARS will crash.
