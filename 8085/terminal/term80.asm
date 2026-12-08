; Software for the 8085/8276 terminal
; written in Z80 assembly, 
; being careful to only use 8085-compatible instructions.

 device NOSLOT64K 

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


; Intel 8276 commands ****************************************************************************
CRT_RESET  equ 00h          ; reset command
CRT_START  equ 20h          ; start display command
CRT_STOP   equ 40h          ; stop display command
CRT_CURSOR equ 80h          ; load cursor command
CRT_EI     equ 0A0h         ; enable interrupts command
CRT_DI     equ 0C0h         ; disable interrupts command
EOSSB      equ 0F3h        ; End Of Screen, Stop Buffering

; Intel 8251 commands ****************************************************************************
UART_MODE   equ 01001100b   ; D7:6 - 1 stop bit, 
                            ; D5:4 - parity disable, 
                            ; D3:2 - 8 data bits,
                            ; D1:0 - clock
                    
; 19200 baud 
CLK_X1      equ 00000001b
; 1200 baud
CLK_X16     equ 00000010b
; 300 baud
CLK_X64     equ 00000011b
                        
UART_RESET  equ 40h

UART_COMMAND equ 00010100b  ; D7 - hunt disabled
                            ; D6 - reset disabled
                            ; D5 - reset /RTS disabled
                            ; D4 - error reset
                            ; D3 - no break
                            ; D2 - receive enable
                            ; D1 - reset /DTR disabled
                            ; D0 - transmit disable


; port numbers ***********************************************************************************
CRT_PARAM   equ 00000000b   ; the parameter register of the 8276
CRT_CMD     equ 00000001b   ; the command register of the 8276
CRT_STATUS  equ 00000001b   ; the status register of the 8276 
                            ; same address as command register,
                            ; but read from rather than written to 
CRT_BUFF    equ 01000000b   ; buffer select for the 8276 

UART_CMD    equ 10000001b   ; command register for the 8251
UART_STATUS equ 10000001b   ; status register for the 825   
                            ; same address as command register,
                            ; but read from rather than written to 
UART_DATA   equ 10000000b   ; data register for the 8251  
RxREADY     equ 00000010b

; screen composition ****************************************************************************

LINE_LEN    equ 80          ; number of character in a row
LINE_NUM    equ 25          ; number of visible rows
                            ; there are 30 rows in the visible region, 
                            ; but we only have enough RAM to use 25
SCREEN_SIZE equ LINE_LEN * LINE_NUM ; size of the Screen memory, 
                            ; ignoring the unused lines in the visible region
                            ; extra line used for the front porch

CURSOR_START equ Screen + LINE_LEN * (LINE_NUM - 1) ; starting address of the cursor 
                            ; at the beginning of the last line of the screen


; Intel 8276 screen composition bytes ************************************************************
; according to VGA timing: http://microvga.com/vga-timing/640x480@60Hz
;
; General timing
; Screen refresh rate	60 Hz
; Vertical refresh	    31.46875 kHz
; Pixel freq.	        25.175 MHz
;
; Horizontal timing (line)
; Polarity of horizontal sync pulse is negative.
; Scanline part	Pixels	Time [µs]
; Visible area	640	    25.422045680238
; Front porch	16	    0.63555114200596
; Sync pulse	96	    3.8133068520357
; Back porch 	48	    1.9066534260179
; Whole line	800	    31.777557100298
;
; Vertical timing (frame)
; Polarity of vertical sync pulse is negative.
; Frame part	Lines	Time [ms]
; Visible area	480	    15.253227408143
; Front porch	10	    0.31777557100298
; Sync pulse	2	    0.063555114200596
; Back porch	33	    1.0486593843098
; Whole frame	525	    16.683217477656

; B7    non-spaced rows
; B6:0  80 characters per row 
SCREEN_COMP_BYTE1 equ 00000000b + 79   

; B7:6  2 rows of vertical retrace
; B5:0  31 rows per frame
;       30 display rows and one for the front porch               
SCREEN_COMP_BYTE2 equ 01000000b + 30     
                            
; B7:4  underline in last line (doesn't matter, we're not using underline)
; B3:0  16 lines per row
SCREEN_COMP_BYTE3 equ 0FFh  

; B7    Non-offset mode for addressing the character generator
; B5:4  Blinking reverse video block cursor
; B3:0  20 character-long horizontal retrace 
SCREEN_COMP_BYTE4 equ 01001001b           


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
ModePtr     equ RAM + 04h   ; pointer into the Modes table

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
    CALL init8251
    RET


; =======================================        
; initialise the CRT controller         +
; =======================================   
init8276:
    XOR A                   ; LD A, 0
    LD (CursorCol), A
    ; set screen composition
    LD A, CRT_RESET
    OUT (CRT_CMD), A
    LD A, SCREEN_COMP_BYTE1
    OUT (CRT_PARAM), A
    LD A, SCREEN_COMP_BYTE2
    OUT (CRT_PARAM), A
    LD A, SCREEN_COMP_BYTE3
    OUT (CRT_PARAM), A
    LD A, SCREEN_COMP_BYTE4
    OUT (CRT_PARAM), A

    ; load cursor
    LD A, CRT_CURSOR
    OUT (CRT_CMD), A
    XOR A                       ; LD A, 0
    OUT (CRT_PARAM), A
    LD A, LINE_NUM - 1
    OUT (CRT_PARAM), A

    CALL clrScr
    
    ; enable interrupts
    LD A, CRT_EI
    OUT (CRT_CMD), A
    
    ; start display
    LD A, CRT_START
    OUT (CRT_CMD), A
    RET


; =======================================
; initialise the UART                   +
; =======================================
init8251:
    LD HL, (ModePtr)    ; check the value of ModePtr
    LD A, H
    CP 07h              
    JP NZ, .cold
    LD A, L
    CP 0
    JP Z, .warm
    CP 16
    JP Z, .warm
    CP 32
    JP Z, .warm
.cold:
    LD HL, Modes
    LD (ModePtr), HL
.warm:
    LD A, (HL)      
    CP 0                ; check if end of Modes table reached
    JP NZ, .cont
    LD HL, Modes        ; if yes, wrap around to the beggining...
    LD (ModePtr), HL    ; ...of the Modes table
.cont:
    CALL writeStr       ; write out the text describing the mode
    CALL scroll       
    INC HL              ; move to the mode byte
    LD A, (HL)
    OUT (UART_CMD), A   ; set mode according to the table
    LD A, UART_COMMAND
    OUT (UART_CMD), A   ; send the command to enable the receiver
    INC HL              ; move to the next entry in the Modes table...
    LD (ModePtr), HL    ; ... and store it to be used next time the mode button is pressed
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

    
 ds 0700h - $, 0
Modes:
 db "300 baud      ", 0, UART_MODE | CLK_X64
 db "1200 baud     ", 0, UART_MODE | CLK_X16
 ; db "19200 baud    ", 0, UART_MODE | CLK_X1 doesn't work stable at this speed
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





