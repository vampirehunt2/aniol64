; Intel 8251 commands ****************************************************************************
UART_MODE   equ 01001111b   ; D7:6 - 1 stop bit, 
                            ; D5:4 - parity disable, 
                            ; D3:2 - 8 data bits,
                            ; D1:0 - x64 clock
                    

; baudrates
BAUD_300    equ 0
BAUD_600    equ 1
BAUD_1200   equ 2
BAUD_2400   equ 3
BAUD_4800   equ 4

                        
UART_RESET  equ 40h

UART_COMMAND equ 00010100b  ; D7 - hunt disabled
                            ; D6 - reset disabled
                            ; D5 - reset /RTS disabled
                            ; D4 - error reset
                            ; D3 - no break
                            ; D2 - receive enable
                            ; D1 - reset /DTR disabled
                            ; D0 - transmit disable

RxREADY     equ 00000010b   ; bitmask for the UART status word

; =======================================
; initialise the UART                   +
; =======================================
init8251:
    LD A, UART_MODE
    OUT (UART_CMD), A
    LD A, UART_COMMAND
    OUT (UART_CMD), A
    RET