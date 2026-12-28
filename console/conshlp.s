         TITLE 'CONSHLP - MVS NON-BLOCKING CONSOLE & WTO HELPER'
*
* C PROTOTYPES:
*   void *consinit(int cib_limit);
*   int   conspoll(void *comm_ptr, char *buf, int max_len);
*   void  conswait(void *comm_ptr);
*   void  conswto(const char *msg);
*   void  consslp(int centiseconds);
*
CONSHLP  CSECT
         ENTRY CONSINIT
         ENTRY CONSPOLL
         ENTRY CONSWAIT
         ENTRY CONSWTO
         ENTRY CONSSLP
*
*---------------------------------------------------------------------*
* CONSINIT(int cib_limit)                                             *
*   Extracts COMM area, frees any START CIB, sets CIBCTR=cib_limit.   *
*   Returns pointer to COMM fields (word 0 = ECB ptr, word 1 = CIB).  *
*---------------------------------------------------------------------*
CONSINIT STM   R14,R12,12(R13)
         LR    R12,R15
         USING CONSINIT,R12
         LR    R10,R13
         LA    R13,SAVEAREA
         ST    R10,4(,R13)
         ST    R13,8(,R10)
*
         L     R4,0(,R1)              R4 = CIB_LIMIT
         EXTRACT COMMADDR,'S',FIELDS=(COMM)
         L     R5,COMMADDR            R5 -> COMM AREA
         LA    R6,4(,R5)              R6 -> CIB ORIGIN PTR
         L     R7,0(,R6)              R7 -> FIRST CIB (IF STARTED)
         LTR   R7,R7                  WAS A START CIB PRESENT?
         BZ    SETCIB                 NO, BATCH JOB - SKIP FREE
         QEDIT ORIGIN=(R6),BLOCK=(R7) FREE START CIB
SETCIB   QEDIT ORIGIN=(R6),CIBCTR=(R4) ALLOW MODIFY COMMANDS
*
         LR    R15,R5                 RETURN COMM_PTR
         L     R13,4(,R13)
         L     R14,12(,R13)
         LM    R0,R12,20(R13)
         BR    R14
*
*---------------------------------------------------------------------*
* CONSWAIT(void *comm_ptr)                                            *
*   Blocking wait until operator issues F or P command.               *
*---------------------------------------------------------------------*
CONSWAIT STM   R14,R12,12(R13)
         LR    R12,R15
         USING CONSWAIT,R12
         L     R5,0(,R1)              R5 = COMM_PTR
         L     R2,0(,R5)              R2 = COMECBPT (ECB ADDRESS)
         WAIT  1,ECB=(R2)
         LM    R14,R12,12(R13)
         BR    R14
*
*---------------------------------------------------------------------*
* CONSPOLL(void *comm_ptr, char *buf, int max_len)                    *
*   Non-blocking check of CIB chain. Returns:                         *
*     0 = No command pending                                          *
*     1 = MODIFY (F) received; command copied to buf (NUL-terminated) *
*     2 = STOP (P) received                                           *
*---------------------------------------------------------------------*
CONSPOLL STM   R14,R12,12(R13)
         LR    R12,R15
         USING CONSPOLL,R12
         LR    R10,R13
         LA    R13,SAVEAREA
         ST    R10,4(,R13)
         ST    R13,8(,R10)
*
         L     R5,0(,R1)              R5 = COMM_PTR
         L     R6,4(,R1)              R6 = OUT BUFFER
         L     R7,8(,R1)              R7 = MAX_LEN
*
         LA    R8,4(,R5)              R8 -> CIB ORIGIN PTR
         L     R9,0(,R8)              R9 -> FIRST CIB
         LTR   R9,R9                  ANY CIB QUEUED?
         BZ    RETNONE                NO
*
         USING CIBDSECT,R9
         CLI   CIBVERB,CIBSTOP        IS IT STOP (P)?
         BE    GOTSTOP
         CLI   CIBVERB,CIBMODFY       IS IT MODIFY (F)?
         BNE   FREECIB                IGNORE OTHER VERBS
*
* COPY MODIFY DATA TO C BUFFER
         LH    R3,CIBDATLN            LENGTH OF COMMAND TEXT
         BCTR  R7,0                   LEAVE ROOM FOR NUL TERMINATOR
         CR    R3,R7                  CLAMP TO MAX_LEN - 1
         BNH   LENOK
         LR    R3,R7
LENOK    LTR   R3,R3
         BNP   ADDNUL
         BCTR  R3,0                   DECREMENT FOR EX MVC
         EX    R3,MOVEDATA
         LA    R6,1(R3,R6)            ADVANCE PAST TEXT
ADDNUL   MVI   0(R6),X'00'            NUL TERMINATE
         LA    R4,1                   RC = 1 (MODIFY)
         B     FREECIB
*
GOTSTOP  LA    R4,2                   RC = 2 (STOP)
*
FREECIB  QEDIT ORIGIN=(R8),BLOCK=(R9) FREE CIB SO NEXT CAN ARRIVE
         LR    R15,R4
         B     DONE
*
RETNONE  SR    R15,R15                RC = 0 (NONE)
DONE     L     R13,4(,R13)
         L     R14,12(,R13)
         LM    R0,R12,20(R13)
         BR    R14
*
*---------------------------------------------------------------------*
* CONSWTO(const char *msg)                                            *
*   Writes a NUL-terminated string (up to 124 chars) to the MVS       *
*   operator console (ROUTCDE=2) and programmer log (ROUTCDE=11).     *
*---------------------------------------------------------------------*
CONSWTO  STM   R14,R12,12(R13)
         LR    R12,R15
         USING CONSWTO,R12
         LR    R10,R13
         LA    R13,SAVEAREA
         ST    R10,4(,R13)
         ST    R13,8(,R10)
*
         L     R2,0(,R1)              R2 -> INPUT NUL-TERMINATED STR
         LTR   R2,R2                  NULL POINTER CHECK
         BZ    WTODONE
*
* MEASURE STRING LENGTH UP TO 124 CHARS (MVS WTO MAX)
         SR    R3,R3                  R3 = LENGTH COUNTER
         LA    R4,124                 R4 = MAX WTO TEXT LENGTH
WTOLENLP CLI   0(R2),X'00'            END OF STRING?
         BE    WTOLENDN
         LA    R2,1(,R2)              NEXT CHAR
         LA    R3,1(,R3)              INCREMENT LEN
         CR    R3,R4                  REACHED 124 CHARS?
         BL    WTOLENLP
*
WTOLENDN LTR   R3,R3                  EMPTY STRING?
         BZ    WTODONE
*
* BUILD WTO LIST: [LL (2B)][FLAGS (2B)][TEXT (N BYTES)]
         LA    R5,4(,R3)              LL = TEXT LEN + 4 HEADER BYTES
         STH   R5,WTOLIST             STORE LL
         XC    WTOLIST+2(2),WTOLIST+2 CLEAR MCS FLAGS
*
         L     R2,0(,R1)              RELOAD SOURCE STRING PTR
         BCTR  R3,0                   DECREMENT LEN FOR EX MVC
         EX    R3,MOVEWTO             COPY TEXT INTO WTOTEXT
*
         WTO   MF=(E,WTOLIST)         ISSUE SVC 35
*
WTODONE  L     R13,4(,R13)
         L     R14,12(,R13)
         LM    R0,R12,20(R13)
         BR    R14
*
*---------------------------------------------------------------------*
* CONSSLP(int centiseconds)                                           *
*   Yields CPU via STIMER WAIT for the given hundredths of a second   *
*   (e.g., 25 = 0.25 seconds).                                        *
*---------------------------------------------------------------------*
CONSSLP  STM   R14,R12,12(R13)
         LR    R12,R15
         USING CONSSLP,R12
         LR    R10,R13
         LA    R13,SAVEAREA
         ST    R10,4(,R13)
         ST    R13,8(,R10)
*
         L     R2,0(,R1)              R2 = CENTISECONDS (BIN)
         LTR   R2,R2                  SKIP IF <= 0
         BNP   SLPDONE
         ST    R2,BINTVL              STORE IN FULLWORD FOR STIMER
         STIMER WAIT,BINTVL=BINTVL
*
SLPDONE  L     R13,4(,R13)
         L     R14,12(,R13)
         LM    R0,R12,20(R13)
         BR    R14
*
MOVEDATA MVC   0(0,R6),CIBDATA
MOVEWTO  MVC   WTOTEXT(0),0(R2)
*
COMMADDR DS    F
BINTVL   DS    F
SAVEAREA DS    18F
*
* WTO PARAMETER LIST BUFFER (128 BYTES MAX = 4 HEADER + 124 TEXT)
WTOLIST  WTO   '1234567890123456789012345678901234567890123456789012345X
               67890123456789012345678901234567890123456789012345678901X
               2345678901234',ROUTCDE=(2,11),DESC=(6),MF=L
WTOTEXT  EQU   WTOLIST+4
*
R0       EQU   0
R1       EQU   1
R2       EQU   2
R3       EQU   3
R4       EQU   4
R5       EQU   5
R6       EQU   6
R7       EQU   7
R8       EQU   8
R9       EQU   9
R10      EQU   10
R11      EQU   11
R12      EQU   12
R13      EQU   13
R14      EQU   14
R15      EQU   15
*
         IEZBITS
CIBDSECT DSECT
         IEZCIB
         END
