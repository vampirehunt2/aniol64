;=========================================================
; CompactFlash Disk Definitions for CP/M 2.2
;
; Media Layout
; ============
;
; Physical CF sector size : 512 bytes
; CP/M logical sector     : 128 bytes
;
; One CP/M sector is stored in one CF sector.
; The remaining 384 bytes of each CF sector are ignored.
;
; Four logical drives are defined:
;
;   A: CF sectors      0 - 32767
;   B: CF sectors  32768 - 65535
;   C: CF sectors  65536 - 98303
;   D: CF sectors  98304 -131071
;
; Effective capacity per drive:
;
;   32768 sectors × 128 bytes
;   = 4,194,304 bytes (4 MiB)
;
; CP/M itself resides in ROM and is copied to RAM at boot.
; No system tracks are required on disk.
;
;=========================================================


;=========================================================
; Disk Parameter Block
;
; The DPB describes the logical filesystem geometry.
; All four drives share this same DPB.
;=========================================================

DPB:

        DEFW    128             ; SPT
                                ; Sectors per track.
                                ;
                                ; Track geometry is completely
                                ; virtual because this is CF media.
                                ;
                                ; 128 sectors/track was chosen so:
                                ;
                                ;   128 sectors × 128 bytes
                                ;   = 16384 bytes
                                ;
                                ; meaning exactly one track equals
                                ; one allocation block.

        DEFB    7               ; BSH
                                ; Block Shift Factor.
                                ;
                                ; Allocation block size:
                                ;
                                ;   128 << BSH
                                ;
                                ;   128 << 7
                                ;   = 16384 bytes

        DEFB    127             ; BLM
                                ; Block Mask.
                                ;
                                ; Must equal:
                                ;
                                ;   (2^BSH)-1
                                ;
                                ;   128-1 = 127

        DEFB    0               ; EXM
                                ; Extent Mask.
                                ;
                                ; Using 16 KiB allocation blocks
                                ; and 256 allocation blocks total.
                                ;
                                ; Verify against your CP/M build if
                                ; it imposes specific EXM values.

        DEFW    255             ; DSM
                                ; Highest allocation block number.
                                ;
                                ; Drive size:
                                ;
                                ;   4 MiB
                                ;
                                ; Block size:
                                ;
                                ;   16 KiB
                                ;
                                ; Number of blocks:
                                ;
                                ;   4194304 / 16384 = 256
                                ;
                                ; Block numbers are therefore:
                                ;
                                ;   0..255
                                ;
                                ; DSM stores the highest block.

        DEFW    511             ; DRM
                                ; Highest directory entry number.
                                ;
                                ; 512 directory entries are
                                ; provided.
                                ;
                                ; Directory entries are numbered:
                                ;
                                ;   0..511

        DEFB    080H            ; AL0
        DEFB    000H            ; AL1
                                ;
                                ; Directory allocation mask.
                                ;
                                ; Directory size:
                                ;
                                ;   512 entries × 32 bytes
                                ;   = 16384 bytes
                                ;
                                ; This exactly consumes one
                                ; 16 KiB allocation block.
                                ;
                                ; Bit 7 of AL0 reserves
                                ; allocation block 0.
                                ;
                                ; No additional directory blocks
                                ; are required.

        DEFW    128             ; CKS
                                ; Directory checksum vector size.
                                ;
                                ; Computed as:
                                ;
                                ;   (DRM + 1) / 4
                                ;
                                ;   512 / 4
                                ;   = 128

        DEFW    0               ; OFF
                                ;
                                ; Number of reserved system tracks.
                                ;
                                ; CP/M is stored in ROM rather than
                                ; on CompactFlash, therefore no
                                ; tracks are reserved.


;=========================================================
; Disk Parameter Headers
;
; One DPH per logical drive.
;
; Each header associates a drive with the common DPB,
; a checksum vector and an allocation vector.
;=========================================================


DPH0:                           ; Drive A:

        DEFW    0               ; XLT pointer
                                ;
                                ; No sector translation table.
                                ; CF media has no rotational latency.

        DEFW    0               ; Scratch pointer 1
        DEFW    0               ; Scratch pointer 2
        DEFW    0               ; Scratch pointer 3
                                ;
                                ; Reserved workspace used by BDOS.

        DEFW    DirBuffer       ; 128-byte directory buffer

        DEFW    DPB             ; Disk Parameter Block

        DEFW    CSV0            ; Directory checksum vector

        DEFW    ALV0            ; Allocation vector


DPH1:                           ; Drive B:

        DEFW    0               ; XLT pointer

        DEFW    0               ; Scratch pointer 1
        DEFW    0               ; Scratch pointer 2
        DEFW    0               ; Scratch pointer 3

        DEFW    DirBuffer
        DEFW    DPB
        DEFW    CSV1
        DEFW    ALV1


DPH2:                           ; Drive C:

        DEFW    0               ; XLT pointer

        DEFW    0               ; Scratch pointer 1
        DEFW    0               ; Scratch pointer 2
        DEFW    0               ; Scratch pointer 3

        DEFW    DirBuffer
        DEFW    DPB
        DEFW    CSV2
        DEFW    ALV2


DPH3:                           ; Drive D:

        DEFW    0               ; XLT pointer

        DEFW    0               ; Scratch pointer 1
        DEFW    0               ; Scratch pointer 2
        DEFW    0               ; Scratch pointer 3

        DEFW    DirBuffer
        DEFW    DPB
        DEFW    CSV3
        DEFW    ALV3


;=========================================================
; Directory Checksum Vectors
;
; One per drive.
;
; CKS = 128
;
; Therefore each checksum vector occupies 128 bytes.
;=========================================================

CSV0:
        DEFS    128

CSV1:
        DEFS    128

CSV2:
        DEFS    128

CSV3:
        DEFS    128


;=========================================================
; Allocation Vectors
;
; One bit per allocation block.
;
; 256 allocation blocks total:
;
;   256 / 8 = 32 bytes
;
; Therefore each ALV occupies 32 bytes.
;=========================================================

ALV0:
        DEFS    32

ALV1:
        DEFS    32

ALV2:
        DEFS    32

ALV3:
        DEFS    32