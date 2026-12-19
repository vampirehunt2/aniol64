; 8085 special instructions *********************************************************************
; defines the two 8085-specific instructions
; that the Z80 assembler doesn't understand
RIM equ 020h
SIM equ 030h


; bitmasks for the SIM instruction ***************************************************************
; https://www.tutorialspoint.com/article/sim-instruction-in-8085
SOD equ 10000000b           ; serial output bit 
SOE equ 01000000b           ; serial output enabled
; bit 5 is a "don't care"
R75 equ 00010000b           ; reset RST 7.5 flip-flop
MSE equ 00001000b           ; mask set enable
M75 equ 00000100b           ; mask the RST 7.5 interrupt
M65 equ 00000010b           ; mask the RST 6.5 interrupt
M55 equ 00000001b           ; mask the RST 5.5 interrupt


; 8085 interrupt addresses ************************************************************************
RST55 equ 002Ch
RST65 equ 0034h
RST75 equ 003Ch
