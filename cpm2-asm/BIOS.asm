
; POWER-ON/RESET
; http://cpuville.com/Code/CPM-on-a-new-computer.html
bios_boot:
    ; CALL dspInit
    ; CALL keyInit
    ; CALL cf_init
    // fall through to wboot

; WARM BOOT
bios_wboot:
    ; disable auto LF and CR, and vice-versa
    LD A, ESC
    OUT (DART_B_DAT), A
    LD A, 'y'
    OUT (DART_B_DAT), A
    LD A, '8'
    OUT (DART_B_DAT), A
        LD A, ESC
    OUT (DART_B_DAT), A
    LD A, 'y'
    OUT (DART_B_DAT), A
    LD A, '9'
    OUT (DART_B_DAT), A

    ; set bdos entry points
    LD HL, 0000h
    LD (HL), 0C3h       ; JP instruction
    INC HL              ; HL = 1
    LD (HL), 03h        ; bios_wboot lower address byte
    INC HL              ; HL = 2
    LD (HL), 0F2h       ; bios_wboot higher address byte
    INC HL              ; HL = 3
    LD (HL), 00000001b  ; IOBYTE, as per http://www.gaby.de/cpm/manuals/archive/cpm22htm/ch6.htm#Section_6.6
                        ; Console assigned to CRT
    INC HL              ; HL = 4
    LD (HL), 00h        ; user = 0, disk = 0
    INC HL              ; HL = 5
    LD (HL), 0C3h       ; JP instruction
    INC HL              ; HL = 6
    LD (HL), 06h        ; bdos entry point lower address byte
    INC HL              ; HL = 7
    LD (HL), 0E4h       ; bdos entry point higher address byte
    LD C, 0             ; pass current disk number to CCP in C
    JP COMMAND


;CONSOLE STATUS, RETURN 0FFH IF CHARACTER READY, 00H IF NOT
bios_const:
    ;LD A, (lastChar)        ; checking what the previous character read was
    ;CP 10                   ; if it was a LF, another character, an CR, is available
    ;JR Z, .yes
    CALL keyPressed
    JR Z, .no
.yes:
    LD A, 0FFh
    RET
.no:
    LD A, 0
    RET

;CONSOLE CHARACTER INTO REGISTER A
;lastChar: db 0
bios_conin:
    ;LD A, (lastChar)        ; checking what the previous character read was
    ;CP 10                   ; if it was an LF, just return an CR
    ;JR NZ, .cont
    ;LD A, 13                ; load CR into A
    ;LD (lastChar), A
    ;RET                     ; return CR in A
;.cont:
    CALL readKey
    ;LD (lastChar), A        ; saving the character read, in case it's an LF
    RET

;CONSOLE CHARACTER OUTPUT FROM REGISTER C
bios_conout:
    LD A, C
    ;CP 10       ; ignore line feeds, the terminal adds them automatically
    ;RET Z
    CALL putChar
    RET

; 12: Printer output
bios_list	
    // no printer support yet
    RET

;15: Paper tape punch output
bios_punch:
    // no tape punch support
    RET 
    
;18: Paper tape reader input
bios_reader:
// no tape punch support
    RET
	
;21: Move disc head to track 0
bios_home:	
    LD A, 0
    LD (Sector), A
    LD (Track), A
    RET

;24: Select disc drive
bios_seldsk:
    LD 	HL, 0000h 	;error return code
	LD 	A, C
	AND 00000011b   ; only have 4 disks
    ; disk number is OK from here on down
    CP 0
    JR Z, .a
    CP 1
    JR Z, .b
    CP 2
    JR Z, .c
    LD HL, DPH3
    RET
.a: 
    LD HL, DPH0
    RET
.b: 
    LD HL, DPH1
    RET
.c:
    LD HL, DPH2
    RET

;27: Set track number
bios_settrk:  
    LD A, C
    LD (Track), A
    RET

;30: Set sector number
bios_setsec:
    LD A, C
    LD (Sector), A
    RET

;33: Set DMA address
bios_setdma:
    LD (DmaAddr), BC
    RET

;36: Read a sector
bios_read:
    CALL cf_setSector
    CALL cf_readSector
    LD A, 00h   ; success
    RET

;39: Write a sector
bios_write:
    CALL cf_setSector
    CALL cf_writeSector
    LD A, 00h   ; success
    RET

;42: Status of list device
bios_listst:
    // no printer support yet
    RET

;45: Sector translation for skewing
; no translation in this case
bios_sectran:
    LD H, B
    LD L, C
    RET

; device drivers
 include "dev/ps2.asm"
 include "dev/tm.asm"
 ; include "dev/bzr.asm"
 include "dev/cf.asm"

; bios variables
Disk: db 0
Track: db 0
Sector: db 0
DmaAddr: dw 00

 include diskparams.asm
    
DirBuffer: ds 128

 defb "EndOfBios"
