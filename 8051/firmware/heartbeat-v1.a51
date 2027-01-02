; SPDX-License-Identifier: LicenseRef-CPUL-1.1
; heartbeat-v1: minimal clean-room MCS-51 test firmware for SG2000 MCU51
; Linker contract relative to AHB-SRAM base 0x05200000 (v1 limit 0x1800):
;   CODE  [0x0000,0x1000)  (limit 4096 bytes)
;   XDATA [0x1000,0x1600)
;   STATUS/HANDSHAKE [0x1600,0x1640)  (private block, only MOVX accesses)
; No SFRs (no GPIO/I2C/WDT/UART/RTC_INFO0/power), no interrupts, no stack use.
; Encoded by firmware/assemble_8051.py (no SDCC on the server).
;
; Status block (XDATA):
;   0x1600  FW_MAGIC      "CB51" (firmware writes)
;   0x1604  FW_VERSION    0x00000001 LE (firmware writes)
;   0x1608  HOST_BOOTKEY  32-bit LE nonce (host writes before reset release)
;   0x160C  FW_BOOTKEY_ECHO = echo of 0x1608 (firmware writes)
;   0x1610  FW_COUNTER    32-bit LE heartbeat, incremented in loop
;   0x1614  FW_SEQ        16-bit LE seqlock (odd while updating, even stable)
;   0x1616  FW_STATE      16-bit LE: 0 init, 1 running
        ORG     0000h
reset:  LJMP    main
        ORG     0010h
main:
        ; clear firmware-owned XDATA fields 0x1610..0x1617 (counter, seq, state)
        CLR     A
        MOV     DPTR,#1610h
        MOVX    @DPTR,A         ; repeated 8x with INC DPTR
        INC     DPTR
        MOVX    @DPTR,A
        INC     DPTR
        MOVX    @DPTR,A
        INC     DPTR
        MOVX    @DPTR,A
        INC     DPTR
        MOVX    @DPTR,A
        INC     DPTR
        MOVX    @DPTR,A
        INC     DPTR
        MOVX    @DPTR,A
        INC     DPTR
        MOVX    @DPTR,A
        ; echo host bootkey 0x1608..0x160B -> 0x160C..0x160F
        MOV     DPTR,#1608h
        MOVX    A,@DPTR
        MOV     DPTR,#160Ch
        MOVX    @DPTR,A
        MOV     DPTR,#1609h
        MOVX    A,@DPTR
        MOV     DPTR,#160Dh
        MOVX    @DPTR,A
        MOV     DPTR,#160Ah
        MOVX    A,@DPTR
        MOV     DPTR,#160Eh
        MOVX    @DPTR,A
        MOV     DPTR,#160Bh
        MOVX    A,@DPTR
        MOV     DPTR,#160Fh
        MOVX    @DPTR,A
        ; version 1 at 0x1604
        MOV     DPTR,#1604h
        MOV     A,#01h
        MOVX    @DPTR,A
        INC     DPTR
        CLR     A
        MOVX    @DPTR,A
        INC     DPTR
        MOVX    @DPTR,A
        INC     DPTR
        MOVX    @DPTR,A
        ; magic "CB51" at 0x1600
        MOV     DPTR,#1600h
        MOV     A,#'C'
        MOVX    @DPTR,A
        INC     DPTR
        MOV     A,#'B'
        MOVX    @DPTR,A
        INC     DPTR
        MOV     A,#'5'
        MOVX    @DPTR,A
        INC     DPTR
        MOV     A,#'1'
        MOVX    @DPTR,A
        ; state=1 running at 0x1616
        MOV     DPTR,#1616h
        MOV     A,#01h
        MOVX    @DPTR,A
        INC     DPTR
        CLR     A
        MOVX    @DPTR,A
loop:
        ; seqlock: seq odd
        MOV     DPTR,#1614h
        MOVX    A,@DPTR
        INC     A
        MOVX    @DPTR,A
        ; 32-bit little-endian counter++ at 0x1610
        MOV     DPTR,#1610h
        MOVX    A,@DPTR
        INC     A
        MOVX    @DPTR,A
        JNZ     done_carry
        INC     DPTR
        MOVX    A,@DPTR
        INC     A
        MOVX    @DPTR,A
        JNZ     done_carry
        INC     DPTR
        MOVX    A,@DPTR
        INC     A
        MOVX    @DPTR,A
        JNZ     done_carry
        INC     DPTR
        MOVX    A,@DPTR
        INC     A
        MOVX    @DPTR,A
done_carry:
        ; seqlock: seq even
        MOV     DPTR,#1614h
        MOVX    A,@DPTR
        INC     A
        MOVX    @DPTR,A
        ; bounded delay (R7=0x20 x 256 inner loops)
        MOV     R7,#20h
dl1:    MOV     R6,#00h
dl2:    DJNZ    R6,dl2
        DJNZ    R7,dl1
        SJMP    loop
        END
