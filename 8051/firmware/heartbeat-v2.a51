; SPDX-License-Identifier: LicenseRef-CPUL-1.1
; heartbeat-v2: minimal clean-room MCS-51 test firmware for SG2000 MCU51
; Linker contract relative to AHB-SRAM base 0x05200000 (image limit 0x1800):
;   CODE  [0x0000,0x1000)  (limit 4096 bytes)
;   XDATA [0x1000,0x1600)
;   STATUS/HANDSHAKE [0x1600,0x1640)  (private block, bitwise byte accesses)
; Effective XDATA mapping contract (v2, unvalidated on hardware):
;   MCU51_CTRL1[31:11] external XDATA offset = 0x05200000 (4 KiB aligned)
;   SFR 0xfd:0xfc = 0x0000 (64 KiB extension, explicitly zeroed before MOVX)
;   physical XDATA = CTRL1_ext + (SFR[0xfd:0xfc] << 16) + DPTR
; Only SFRs 0xfc/0xfd are written (zero); no GPIO/I2C/WDT/UART/RTC_INFO0,
; no interrupts, no stack use. Encoded by firmware/assemble_8051.py from this file.
;
; Status block (XDATA, little-endian):
;   0x1600  FW_MAGIC          "CB51" (firmware writes)
;   0x1604  FW_VERSION        0x00000002 LE (firmware writes)
;   0x1608  HOST_BOOTKEY      32-bit LE nonce (host writes before reset release)
;   0x160C  FW_BOOTKEY_ECHO   echo of 0x1608 (firmware writes)
;   0x1610  FW_COUNTER        32-bit LE heartbeat, incremented in loop
;   0x1614  FW_SEQ            32-bit LE seqlock (odd while updating, even stable)
;   0x1618  FW_STATE          16-bit LE: 0 init, 1 running
;   0x161A  reserved          16-bit zero (untouched)
        ORG     0000h
reset:  LJMP    main
        ORG     0010h
main:
        ; XDATA extension SFRs must be zero before the first MOVX
        CLR     A
        MOV     0FCh,A
        MOV     0FDh,A
        ; clear firmware-owned fields 0x1610..0x1619 (counter, seq, state)
        MOV     DPTR,#1610h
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
        ; version 2 (LE) at 0x1604..0x1607
        MOV     DPTR,#1604h
        MOV     A,#02h
        MOVX    @DPTR,A
        INC     DPTR
        CLR     A
        MOVX    @DPTR,A
        INC     DPTR
        MOVX    @DPTR,A
        INC     DPTR
        MOVX    @DPTR,A
        ; magic "CB51" at 0x1600..0x1603
        MOV     DPTR,#1600h
        MOV     A,#43h
        MOVX    @DPTR,A
        INC     DPTR
        MOV     A,#42h
        MOVX    @DPTR,A
        INC     DPTR
        MOV     A,#35h
        MOVX    @DPTR,A
        INC     DPTR
        MOV     A,#31h
        MOVX    @DPTR,A
        ; state=1 running at 0x1618..0x1619
        MOV     DPTR,#1618h
        MOV     A,#01h
        MOVX    @DPTR,A
        INC     DPTR
        CLR     A
        MOVX    @DPTR,A
loop:
        ; seqlock: 32-bit seq++ (even -> odd) at 0x1614
        ; carry-safe: low byte stays 0xff (odd) until higher bytes done
        MOV     DPTR,#1614h
        MOVX    A,@DPTR
        INC     A
        JNZ     s1_lo
        INC     DPTR
        MOVX    A,@DPTR
        INC     A
        JNZ     s1_b1
        INC     DPTR
        MOVX    A,@DPTR
        INC     A
        JNZ     s1_b2
        INC     DPTR
        MOVX    A,@DPTR
        INC     A
        MOVX    @DPTR,A
        CLR     A
        MOV     DPTR,#1616h
        MOVX    @DPTR,A
        MOV     DPTR,#1615h
        MOVX    @DPTR,A
        MOV     DPTR,#1614h
        MOVX    @DPTR,A
        LJMP    s1_done
s1_b1:  MOVX    @DPTR,A
        MOV     DPTR,#1614h
        CLR     A
        MOVX    @DPTR,A
        LJMP    s1_done
s1_b2:  MOVX    @DPTR,A
        CLR     A
        MOV     DPTR,#1615h
        MOVX    @DPTR,A
        MOV     DPTR,#1614h
        MOVX    @DPTR,A
        LJMP    s1_done
s1_lo:  MOVX    @DPTR,A
s1_done:
        ; 32-bit little-endian counter++ at 0x1610
        MOV     DPTR,#1610h
        MOVX    A,@DPTR
        INC     A
        MOVX    @DPTR,A
        JNZ     cnt_done
        INC     DPTR
        MOVX    A,@DPTR
        INC     A
        MOVX    @DPTR,A
        JNZ     cnt_done
        INC     DPTR
        MOVX    A,@DPTR
        INC     A
        MOVX    @DPTR,A
        JNZ     cnt_done
        INC     DPTR
        MOVX    A,@DPTR
        INC     A
        MOVX    @DPTR,A
cnt_done:
        ; seqlock: 32-bit seq++ (odd -> even) at 0x1614
        ; carry-safe: low byte stays 0xff (odd) until higher bytes done
        MOV     DPTR,#1614h
        MOVX    A,@DPTR
        INC     A
        JNZ     s2_lo
        INC     DPTR
        MOVX    A,@DPTR
        INC     A
        JNZ     s2_b1
        INC     DPTR
        MOVX    A,@DPTR
        INC     A
        JNZ     s2_b2
        INC     DPTR
        MOVX    A,@DPTR
        INC     A
        MOVX    @DPTR,A
        CLR     A
        MOV     DPTR,#1616h
        MOVX    @DPTR,A
        MOV     DPTR,#1615h
        MOVX    @DPTR,A
        MOV     DPTR,#1614h
        MOVX    @DPTR,A
        LJMP    s2_done
s2_b1:  MOVX    @DPTR,A
        MOV     DPTR,#1614h
        CLR     A
        MOVX    @DPTR,A
        LJMP    s2_done
s2_b2:  MOVX    @DPTR,A
        CLR     A
        MOV     DPTR,#1615h
        MOVX    @DPTR,A
        MOV     DPTR,#1614h
        MOVX    @DPTR,A
        LJMP    s2_done
s2_lo:  MOVX    @DPTR,A
s2_done:
        ; bounded delay (R7=0x20 x 256 inner loops)
        MOV     R7,#20h
dl1:    MOV     R6,#00h
dl2:    DJNZ    R6,dl2
        DJNZ    R7,dl1
        LJMP    loop
        END
