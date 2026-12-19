; port numbers ***********************************************************************************

COUNTER0_PORT   equ 11100000b
COUNTER1_PORT   equ 11100001b
COUNTER2_PORT   equ 11100010b
COUNTER_CW_PORT equ 11100011b


; control words **********************************************************************************

COUNTER0_SC     equ 00000000b
COUNTER1_SC     equ 01000000b
COUNTER2_SC     equ 10000000b

WRITE_2_BYTES   equ 00110000b
SUQARE_WAVE     equ 00000110b

; baudrat dividers ***************************************************************************************

BAUDRATE300H    equ 1
BAUDRATE300L    equ 4

BAUDRATE600H    equ 0
BAUDRATE600L    equ 130

BAUDRATE1200H   equ 0
BAUDRATE1200L   equ 65

BAUDRATE2400H   equ 0
BAUDRATE2400L   equ 33

BAUDRATE4800H   equ 0
BAUDRATE4800L   equ 16


init8254:
    ; init counter 0 as a divide-by-2 to feed the CLK input on the UART
    LD A, COUNTER0_SC | WRITE_2_BYTES | SUQARE_WAVE
    OUT (COUNTER_CW_PORT), A
    LD A, 2
    OUT (COUNTER0_PORT), A
    LD A, 0
    OUT (COUNTER0_PORT), A

    ; setup the baudrate generator mode
    LD A, COUNTER1_SC | WRITE_2_BYTES | SUQARE_WAVE
    OUT (COUNTER_CW_PORT), A

    ; select a baudrate
    LD HL, (BaudRatePtr)    ; check the value of BaudRatePtr
    LD A, H
    CP 07h                  ; higher byte
    JP NZ, .cold
    LD A, L                 ; check if lower byte is aligned to a 16-byte boundary within the BAUD_RATES table
    AND 00001111b
    JP NZ, .cold
    JP Z, .warm
.cold:
    LD HL, BAUD_RATES
    LD (BaudRatePtr), HL
.warm:
    LD A, (HL)      
    CP 0                ; check if end of BAUD_RATES table reached
    JP NZ, .cont
    LD HL, BAUD_RATES   ; if yes, wrap around to the beggining...
    LD (BaudRatePtr), HL; ...of the BAUD_RATES table
.cont:
    CALL writeStr           ; write out the text indicating the baudrate
    CALL scroll       
    INC HL                  ; move to the baudrate low byte
    LD A, (HL)
    OUT (COUNTER1_PORT), A  ; set baudrate according to the table
    INC HL                  ; move to the baudrate high byte
    LD A, (HL)
    OUT (COUNTER1_PORT), A  ; set baudrate according to the table
    INC HL                  ; move to the next entry in the Modes table...
    LD (BaudRatePtr), HL    ; ... and store it to be used next time the mode button is pressed
    RET

