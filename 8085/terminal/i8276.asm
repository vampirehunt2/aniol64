; Intel 8276 commands ****************************************************************************
CRT_RESET  equ 00h          ; reset command
CRT_START  equ 20h          ; start display command
CRT_STOP   equ 40h          ; stop display command
CRT_CURSOR equ 80h          ; load cursor command
CRT_EI     equ 0A0h         ; enable interrupts command
CRT_DI     equ 0C0h         ; disable interrupts command
EOSSB      equ 0F3h        ; End Of Screen, Stop Buffering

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
LATCH       equ 11000000b   ; latch controls the baudrate and the font selection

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