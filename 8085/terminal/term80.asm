; Software for the 8085/8276 terminal
; written in Z80 assembly, 
; being careful to only use 8085-compatible instructions.

 device NOSLOT64K 


; special characters ******************************************************************************
BELL equ 07h
FORM_FEED equ 12h


; memory map **************************************************************************************
ROM         equ 0000h
RAM         equ 8000h           ; beginning of RAM
RAM_SIZE    equ 2048
STACK       equ RAM + RAM_SIZE  ; top of RAM


; variables for the program ***********************************************************************
CharFeed   equ RAM + 00h    ; pointer into the screen memory 
                            ; indicating next character to be fed to the 8276
                            ; 2 bytes
CurrLine    equ RAM + 02h   ; current screen line
CursorCol   equ RAM + 03h   ; column in which the cursor is displayed
BaudRatePtr equ RAM + 04h   ; pointer into the Modes table

Screen      equ RAM + 10h   ; screen memory



; ************************************************************************************************
; ************************* Start of program *****************************************************
; ************************************************************************************************
 org 0000h  ; cold boot 
    LD SP, STACK
    CALL init
    LD A, 0 | MSE | M65 ; mask RST 6.5, unmask RST 5.5 and RTS 7.5
 db SIM                 ; Z80 assembler doesn't recognise the SIM instruction
    EI
    JP main


; RST 5.5 interrupt controls the vertical blanking interrupt
; from the 8276
 ds RST55 - $, 0
    JP handleRst55


; RST 7.5 responds to the Buffer Ready signal from the 8276
; it sends one row of character data, incrementing HL each time
; the loop is completely unrolled for performance
 ds RST75 - $, 0
printLine:
    PUSH AF
    PUSH HL
    LD A, (CurrLine)
    CP LINE_NUM
    JP NZ, .cont
    LD A, EOSSB
    OUT (CRT_BUFF), A
    JP .end
.cont:
    INC A
    LD (CurrLine), A
    LD HL, (CharFeed)
    ; repeat 80 times
    LD A, (HL)              ; load a character from the screen memory
    OUT (CRT_BUFF), A       ; send it to the 8276 buffer
    INC HL                  ; move to the next character
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL 
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL 
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL 
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL 
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL 
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL 
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL 
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL 
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL                
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL 
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL 
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL 
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL 
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL 
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL 
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL 
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL 
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL 
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL 
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL 
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL
    LD A, (HL)              ; load a character from the screen memory
    OUT (CRT_BUFF), A       ; send it to the 8276 buffer
    INC HL                  ; move to the next character
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL 
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL 
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL 
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL 
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL 
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL 
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL 
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL 
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL                
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL 
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL 
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL 
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL 
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL 
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL 
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL 
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL 
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL 
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL 
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL 
    LD A, (HL)              
    OUT (CRT_BUFF), A       
    INC HL
    ; done with 80 iterations
    LD (CharFeed), HL
.end:
    LD A, R75   ; reset the interrupt flip-flop
 db SIM         ; Z80 assembler doesn't recognise the SIM instruction
    POP HL
    POP AF
    EI
    RET


; =======================================
; initialise the hardware               +
;========================================
init:
    CALL init8276
    CALL init8254
    CALL init8251
    RET


; ===================================================================
; main program loop                                                 +
; queries the 8251 for new characters received                      +
; and puts them into the screen memory - if they're characters      +
; or processes them - if they're escape codes.                      +
;====================================================================
main:
    IN A, (UART_STATUS) ; read the 8251 UART status
    AND RxREADY         ; check if charater is eceived
    CP 0
    JP Z, main          ; if not, try again
    IN A, (UART_DATA)   ; if character received, read it in
    ; check for special characters
    CP BELL
    JP Z, .beep
    CP FORM_FEED
    JP Z, .clr
    CALL putChar
    JP main
.beep:
    CALL beep
    JP main
.clr:
    CALL clrScr
    JP main


;====================================================================
; clear screen memory                                               +
;====================================================================
clrScr:
    LD HL, Screen
    LD BC, SCREEN_SIZE
.loop:
    LD A, 20h                   ; SPACE
    LD (HL), A
    INC HL
    DEC BC
    LD A, B
    OR C
    JP NZ, .loop


;====================================================================
; puts the char on the screen at current cursor position            +
; and advances the cursor                                           +
; character ASCII code passed in A                                  +
; ===================================================================
putChar:
    CP 13                   ; check for newline character
    JP Z, scroll            ; if found, scroll
    PUSH AF                 ; save character on stack 
    LD HL, CURSOR_START
    LD B, 0
    LD A, (CursorCol)
    LD C, A
    ADD HL, BC              ; current address into Screen memory at cursor position in HL
    POP AF                  ; restore character from stack
    LD (HL), A              ; put character into screen memory
    LD A, (CursorCol)       ; increment the column counter
    INC A
    LD (CursorCol), A
    CP LINE_LEN             ; check if we've reached the end of the line
    JP Z, scroll
    ; move the cursor on screen 
    LD A, CRT_CURSOR
    OUT (CRT_CMD), A
    LD A, (CursorCol) 
    OUT (CRT_PARAM), A
    LD A, LINE_NUM - 1      ; last line
    OUT (CRT_PARAM), A
    RET


;====================================================================
; writes a string to screen at current cursor position              +
; string address passed in HL                                       +
; ===================================================================
writeStr:
    LD A, (HL)
    CP 0
    JP Z, .end
    PUSH HL
    CALL putChar
    POP HL
    INC HL
    JP writeStr
.end:
    RET


; =======================================================
; Scroll the screen by shifting the Screen memory up    +
; by one line and clearing the last line                +
; =======================================================
scroll:
    PUSH HL
    PUSH BC
    PUSH DE
    ; iterate through the Screen memory to shift the contents up by one line
    LD HL, Screen
    LD DE, Screen + LINE_LEN
    LD BC, SCREEN_SIZE - LINE_LEN
.loop           
    LD A, (DE)
    LD (HL), A
    INC HL
    INC DE
    DEC BC
    LD A, B
    OR C
    JP NZ, .loop

    ; clear the last line of display
    LD HL, CURSOR_START
    LD B, LINE_LEN
    LD A, 20h               ; SPACE
.loop2:
    LD (HL), A
    INC HL
    DEC B
    JP NZ, .loop2

    ; move the cursor on screen 
    LD A, CRT_CURSOR
    OUT (CRT_CMD), A
    XOR A                   ; LD A, 0
    LD (CursorCol), A       ; store new cursor X position
    OUT (CRT_PARAM), A
    LD A, LINE_NUM - 1      ; last line
    OUT (CRT_PARAM), A
    POP DE
    POP BC
    POP HL
    RET


; =======================================
; handle vertical blank interrupt       +
; =======================================
handleRst55:
    PUSH AF
    PUSH HL
    IN A, (CRT_STATUS)      ; clear the interrupt
    LD HL, Screen           ; point HL to the beginning of screen memory
    LD (CharFeed), HL
    XOR A
    LD (CurrLine), A
    POP HL
    POP AF
    EI
    RET


beep:
    PUSH BC
    LD A, SOD | SOE
 db SIM
    LD B, 0
.loop:
    NOP
    NOP
    NOP
    DEC B
    JP NZ, .loop
    LD A, SOE
 db SIM   
    POP BC
    RET


 include i8085.asm
 include i8276.asm
 include i8251.asm
 include i8254.asm

    
 ds 0700h - $, 0
BAUD_RATES:
 db "300 baud     ", 0, BAUDRATE300L, BAUDRATE300H
 db "600 baud     ", 0, BAUDRATE600L, BAUDRATE600H
 db "1200 baud    ", 0, BAUDRATE1200L, BAUDRATE1200H
 db "2400 baud    ", 0, BAUDRATE2400L, BAUDRATE2400H
 db "4800 baud    ", 0, BAUDRATE4800L, BAUDRATE4800H
 db 0   ; marks end of modes table

 ds 2048 - $, 0
TEST_SCREEN:
 db "12345678901234567890123456789012345678901234567890123456789012345678901234567890"
 db "0        1         2         3         4         5         6         7         8"                       
 db "test1test2test3test4test5test6test7test8test1test2test3test4test5test6test7test8"
 db "iv                                                                            iv"
 db "v                                                                              v"
 db "vi                                                                            vi"
 db "                                                                               ", 10000000b
 db "                         This is a test screen                                 ", 10000001b
 db "                         This is a test screen                                 ", 10000100b
 db "                         This is a test screen                                 ", 10000101b
 db "                         This is a test screen                                 ", 10001000b
 db "                         This is a test screen                                 ", 10001001b
 db "                         This is a test screen                                 ", 10001100b
 db "                         This is a test screen                                 ", 10001101b
 db "                         This is a test screen                                 ", 10010000b
 db "                         This is a test screen                                 ", 10010001b
 db "                         This is a test screen                                 ", 10010100b
 db "                         This is a test screen                                 ", 10010101b
 db "                         This is a test screen                                 ", 10011000b
 db "                         This is a test screen                                 ", 10011001b
 db "                         This is a test screen                                 ", 10011100b
 db "                         This is a test screen                                 ", 10011101b
 db "                         This is a test screen                                 ", 10000010b
 db "                           Blinking Text                                       ", 10000000b 
 db "xxv                                                                          xxv" 





