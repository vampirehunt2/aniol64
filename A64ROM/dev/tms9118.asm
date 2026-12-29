; Screen resolution ************************************************************************
MAX_X   equ 39
MAX_Y   equ 23

SCREEN_SIZE equ (MAX_X + 1) * (MAX_Y + 1)
LINE_LEN equ (MAX_X + 1)
NAME_TABLE_START equ 0000h


LF    equ 10
CR	  equ 13

CURSOR_ON equ 10000000b
CURSOR_OFF equ 01111111b


; Colours **********************************************************************************
BLACK equ 01h
BLUE equ 05h
GREEN equ 02h
CYAN equ 07h
OLIVE equ 0Ch
SAPPHIRE equ 04h
RED equ 08h
PURPLE equ 0Dh
YELLOW equ 0Bh
ORANGE equ 0Ah
PINK equ 09h
WHITE equ 0Fh 


; VDP ports ********************************************************************************************

VDP_DATA_READ equ 11011000b
VDP_STATUS_READ equ 11011001b
VDP_DATA_WRITE equ 11011010b
VDP_CMD_WRITE equ 11011011b


; VDP control sequences ******************************************************************************
REGISTER_SELECT equ 10000000b
ADDRESS_READ    equ 00000000b
ADDRESS_WRITE    equ 01000000b


; VDP register values for Text Mode ******************************************************************
VDP_REG0        equ 00000000b   ; D7-D2 - zeroes
                                ; D1    - M3 (zero for text mode)
                                ; D0    - etxternal VDP disabled

VDP_REG1        equ 11110000b   ; D7    - 16KB RAM
                                ; D6    - display enable
                                ; D5    - interrupt enable
                                ; D4-3  - M1-M2, 10 for text mode
                                ; D2    - always 0
                                ; D1-0  - sprite size options, irrelevant in text mode

; registers 2 through 4 define the location of the following image component in VRAM:
; name table (ASCII codes when in text mode):   0000h   (0K)
; pattern table (fonts when in text mode):      0800h   (2K)    
; colour table:                                 1000h   (4K) not relevant for text mode                    

VDP_REG2        equ 00h         ; upper nibble  - always 0s
                                ; lower nibble  - upper 4 bits of the name table address in VRAM

VDP_REG3        equ 10h         ; upper 8 bits of the 14 bit colour table address in VRAM
                                ; not relevant for text mode

VDP_REG4        equ 00000001b   ; D7-3  - always 0s
                                ; D2-0  - upper 3 bits of the pattern (font) table address in VRAM


; text colour register
;                   foreground     background 
VDP_REG7        equ (WHITE * 16) | BLACK

VDP_INIT_TABLE: 
    db VDP_REG0,    REGISTER_SELECT | 0
    db VDP_REG1,    REGISTER_SELECT | 1
    db VDP_REG2,    REGISTER_SELECT | 2
    db VDP_REG3,    REGISTER_SELECT | 3
    db VDP_REG4,    REGISTER_SELECT | 4
    db 0,           REGISTER_SELECT | 5
    db 0,           REGISTER_SELECT | 6
    db VDP_REG7,    REGISTER_SELECT | 7

Blank: ds 20h, MAX_X + 1


dspInit:
    ; wait for the 9118 to come out of reset
    LD A, 100
    CALL delay      

    ; initialise the VDP registers
    LD HL, VDP_INIT_TABLE
    LD B, 16
.loop:
    LD A, (HL)
    OUT (VDP_CMD_WRITE), A
    INC HL
    DEC B
    JR NZ, .loop

    ; send the font data:
    LD A, 0                     ; lower byte of VRAM address
    OUT (VDP_CMD_WRITE), A
    LD A, ADDRESS_WRITE | 08h   ; higher 6 bits of VRAM address
    OUT (VDP_CMD_WRITE), A
    LD HL, FontData
    LD BC, EndOfFont - FontData
.loop1:
    LD A, (HL)
    OUT (VDP_DATA_WRITE), A
    INC HL
    DEC BC
    LD A, B
    OR C
    JR NZ, .loop1

    ; send an inverted copy of font data for use as cursor
    LD HL, FontData
    LD BC, EndOfFont - FontData
.loop2:
    LD A, (HL)
    CPL
    OUT (VDP_DATA_WRITE), A
    INC HL
    DEC BC
    LD A, B
    OR C
    JR NZ, .loop2

    CALL clrScr
    RET

putChar:
    OUT (VDP_DATA_WRITE), A
    JP _advanceCursor

getChar:
    IN A, (VDP_DATA_READ)
    AND CURSOR_OFF
    JP _advanceCursor

nextLine:
    CALL cursorOff
    LD A, 0
    LD (CurX), A
    LD A, (CurY)
    CP MAX_Y
    JR Z, .scroll
    INC A
    LD (CurY), A
    JR .cont
.scroll:
    CALL scroll
.cont:
    CALL _setVramWriteAddr
    RET

gotoXY:
    CALL cursorOff
    LD A, B
    LD (CurX), A
    LD A, C
    LD (CurY), A
    CALL _setVramWriteAddr
    CALL cursorOn
    RET

writeLn:
	CALL writeStr
	CALL nextLine
	RET

home:
    PUSH BC
    LD B, 0
    LD C, 0
    CALL gotoXY
    POP BC
    RET

writeStr:
    PUSH IX
.loop:
    LD A, (IX)
    CP 0
    JR Z, .end
    CALL putChar
    INC IX
    JR .loop
.end:
    POP IX
    RET

getCurX:
    LD A, (CurX)
    RET

getCurY:
    LD A, (CurY)
    RET

scroll:
    PUSH HL
    PUSH BC
    PUSH DE
    LD HL, NAME_TABLE_START + LINE_LEN  ; beginning of second line of display
    LD DE, NAME_TABLE_START             ; beginning of first line of display
    LD BC, SCREEN_SIZE - LINE_LEN       
.loop:
    LD A, L                             ; set starting address
    OUT (VDP_CMD_WRITE), A
    LD A, H
    ; OR ADDRESS_READ                   ; included for clarity, not actually required, as ADDRESS_READ is 0
    OUT (VDP_CMD_WRITE), A
    IN A, (VDP_DATA_READ)               ; read a character 
    PUSH AF                             ; save it for later
    LD A, E                             ; set target address
    OUT (VDP_CMD_WRITE), A
    LD A, D
    OR ADDRESS_WRITE
    OUT (VDP_CMD_WRITE), A
    POP AF                              ; restore the character read
    OUT (VDP_DATA_WRITE), A             ; write it to the target address
    INC HL                              ; move to the next character
    INC DE
    DEC BC
    LD A, B
    OR C                                ; end of screen memory?
    JR NZ, .loop
    ; clear last line of the display
    LD HL, NAME_TABLE_START + (MAX_Y * LINE_LEN)
    LD A, L
    OUT (VDP_CMD_WRITE), A
    LD A, H
    OR ADDRESS_WRITE
    OUT (VDP_CMD_WRITE), A
    LD B, LINE_LEN
    LD A, 20h   ; space
.loop1:
    OUT (VDP_DATA_WRITE), A
    DJNZ .loop1
    CALL _setVramWriteAddr
    POP DE
    POP BC
    POP HL
    RET

cursorLShift:
    LD A, (CurX)
    CP 0
    RET Z
    DEC A
    LD (CurX), A
    CALL _setVramWriteAddr
    RET

cursorOn:
    LD A, (Cursor)
    CP TRUE
    RET NZ
    CALL _setVramReadAddr
    IN A, (VDP_DATA_READ)
    OR CURSOR_ON
    PUSH AF
    CALL _setVramWriteAddr
    POP AF
    OUT (VDP_DATA_WRITE), A
    CALL _setVramWriteAddr
    RET

cursorOff:
    CALL _setVramReadAddr
    IN A, (VDP_DATA_READ)
    AND CURSOR_OFF
    PUSH AF
    CALL _setVramWriteAddr
    POP AF
    OUT (VDP_DATA_WRITE), A
    CALL _setVramWriteAddr
    RET

clrScr:
    PUSH BC
    ; setup VRAM address to the beginning of the name table: 0000h

    XOR A   ; LD A, 0                   ; lower byte of VRAM address
    OUT (VDP_CMD_WRITE), A      
    LD A, ADDRESS_WRITE                 ; higher byte of VRAM address
    OUT (VDP_CMD_WRITE), A

    ; fill in the name table with spaces
    LD BC, (MAX_X + 1) * (MAX_Y + 1)    ; size of name table
.loop:
    LD A, 20h                           ; space
    OUT (VDP_DATA_WRITE), A
    DEC BC
    LD A, B
    OR C
    JR NZ, .loop

    ; go back to the beginning of VRAM
    XOR A   ; LD A, 0                   ; lower byte of VRAM address
    OUT (VDP_CMD_WRITE), A      
    LD A, ADDRESS_WRITE | 00h           ; higher byte of VRAM address
    OUT (VDP_CMD_WRITE), A

    CALL home
    POP BC
    RET

_setVramWriteAddr:
    PUSH HL
    PUSH BC
    LD A, (CurY)
    LD C, A
    LD B, 0
    LD HL, MAX_X + 1
    CALL u16_mul
    LD A, (CurX)
    LD C, A
    LD B, 0
    CALL u16_add
    LD A, L
    OUT (VDP_CMD_WRITE), A
    LD A, H
    OR ADDRESS_WRITE
    OUT (VDP_CMD_WRITE), A
    POP BC
    POP HL
    RET

_setVramReadAddr:
    PUSH HL
    PUSH BC
    LD A, (CurY)
    LD C, A
    LD B, 0
    LD HL, MAX_X + 1
    CALL u16_mul
    LD A, (CurX)
    LD C, A
    LD B, 0
    CALL u16_add
    LD A, L
    OUT (VDP_CMD_WRITE), A
    LD A, H
    ;OR ADDRESS_READ
    OUT (VDP_CMD_WRITE), A
    POP BC
    POP HL
    RET


_advanceCursor:
    PUSH AF
    LD A, (CurX)
    CP MAX_X
    JR Z, .wrap
    INC A
    LD (CurX), A
    JR .end
.wrap:
    XOR A   ; LD A, 0
    LD (CurX), A
    LD A, (CurY)
    CP MAX_Y
    JR Z, .scroll
    INC A
    LD (CurY), A
    JR .end
.scroll:
    CALL scroll
.end:
    CALL _setVramWriteAddr
    CALL cursorOn
    POP AF
    RET

FontData:
 incbin dev/6x7block.fnt
EndOfFont equ $


