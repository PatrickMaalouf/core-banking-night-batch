       IDENTIFICATION DIVISION.
       PROGRAM-ID. MTHEND.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT PARM-FILE ASSIGN TO 'data/PARMS.DAT'
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-PARM-STATUS.
           SELECT RATE-FILE ASSIGN TO 'data/RATES.DAT'
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-RATE-STATUS.
           SELECT BRANCH-FILE ASSIGN TO 'data/BRANCHES.DAT'
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-BRANCH-STATUS.
           SELECT MAST-FILE ASSIGN TO 'data/ACCOUNTS.DAT'
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-MAST-STATUS.
           SELECT INTMAST-FILE ASSIGN TO 'out/INTMAST.DAT'
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-INTMAST-STATUS.
       DATA DIVISION.
       FILE SECTION.
       FD  PARM-FILE.
       01  PARM-REC.
           05  PARM-MONTH-END  PIC 9(8).
       FD  RATE-FILE.
       01  RATE-REC.
           05  RR-ACC-TYPE     PIC X(1).
           05  RR-MAX-BALANCE  PIC S9(8)V99 SIGN IS TRAILING SEPARATE.
           05  RR-RATE         PIC 99V999.
       FD  BRANCH-FILE.
       01  BRANCH-REC.
           05  BF-CODE         PIC X(4).
           05  BF-NAME         PIC X(26).
       FD  MAST-FILE.
           COPY ACCREC.
       FD  INTMAST-FILE.
       01  INTMAST-REC         PIC X(64).
       WORKING-STORAGE SECTION.
       01  WS-PARM-STATUS      PIC XX.
           88  PARM-OK                 VALUE '00'.
       01  WS-RATE-STATUS      PIC XX.
           88  RATE-OK                 VALUE '00'.
           88  RATE-EOF                VALUE '10'.
       01  WS-PARM-OPEN-FLAG   PIC X   VALUE 'N'.
           88  PARM-IS-OPEN            VALUE 'Y'.
           88  PARM-IS-CLOSED          VALUE 'N'.
       01  WS-RATE-OPEN-FLAG   PIC X   VALUE 'N'.
           88  RATE-IS-OPEN            VALUE 'Y'.
           88  RATE-IS-CLOSED          VALUE 'N'.
       01  WS-EOF-FLAG         PIC X   VALUE 'N'.
           88  END-OF-FILE             VALUE 'Y'.
           88  NOT-END-OF-FILE         VALUE 'N'.

       01  WS-MONTH-END        PIC 9(8).
       01  WS-MONTH-END-PARTS  REDEFINES WS-MONTH-END.
           05  WS-ME-YEAR      PIC 9(4).
           05  WS-ME-MONTH     PIC 99.
           05  WS-ME-DAY       PIC 99.
       01  WS-NEXT-DAY         PIC 9(8).

           COPY INTPARM.

       01  WS-ACCOUNTS-READ    PIC 9(7)      VALUE 0.
       01  WS-ACCOUNTS-WRITTEN PIC 9(7)      VALUE 0.
       01  WS-WARNINGS         PIC 9(7)      VALUE 0.
       01  WS-INT-CREDITED     PIC 9(11)V99  VALUE 0.
       01  WS-INT-CHARGED      PIC 9(11)V99  VALUE 0.
       01  WS-COUNT-ED         PIC Z,ZZZ,ZZ9.
       01  WS-AMOUNT-ED        PIC ZZ,ZZZ,ZZZ,ZZ9.99.
       01  WS-MONTH-END-ED     PIC 9999/99/99.

       01  WS-RATE-MAX         PIC 99      VALUE 20.
       01  WS-RATE-COUNT       PIC 99      VALUE 0.
       01  WS-RATE-TABLE.
           05  WS-RATE-ENTRY   OCCURS 1 TO 20 TIMES
                               DEPENDING ON WS-RATE-COUNT
                               INDEXED BY RT-IDX.
               10  RT-ACC-TYPE     PIC X(1).
               10  RT-MAX-BALANCE  PIC S9(8)V99.
               10  RT-RATE         PIC 99V999.
       01  WS-SUB              PIC 99.
       01  WS-MAX-ED           PIC ZZ,ZZZ,ZZ9.99-.
       01  WS-RATE-ED          PIC Z9.999.
       01  WS-BRANCH-STATUS    PIC XX.
           88  BRANCH-OK               VALUE '00'.
           88  BRANCH-EOF              VALUE '10'.
       01  WS-BRANCH-OPEN-FLAG PIC X   VALUE 'N'.
           88  BRANCH-IS-OPEN          VALUE 'Y'.
           88  BRANCH-IS-CLOSED        VALUE 'N'.
       01  WS-BRANCH-MAX       PIC 99      VALUE 50.
       01  WS-BRANCH-COUNT     PIC 99      VALUE 0.
       01  WS-PREV-BRANCH      PIC X(4).
       01  WS-BRANCH-TABLE.
           05  WS-BRANCH-ENTRY OCCURS 1 TO 50 TIMES
                               DEPENDING ON WS-BRANCH-COUNT
                               ASCENDING KEY IS BR-CODE
                               INDEXED BY BR-IDX.
               10  BR-CODE         PIC X(4).
               10  BR-NAME         PIC X(26).

      * Lookup inputs and outputs
       01  WS-LOOKUP-TYPE      PIC X(1).
       01  WS-LOOKUP-BALANCE   PIC S9(8)V99.
       01  WS-ANNUAL-RATE      PIC 99V999.
       01  WS-RATE-FLAG        PIC X.
           88  RATE-FOUND              VALUE 'Y'.
           88  RATE-NOT-FOUND          VALUE 'N'.
       01  WS-LOOKUP-BRANCH    PIC X(4).
       01  WS-BRANCH-NAME      PIC X(26).
       01  WS-BAL-ED           PIC ZZ,ZZZ,ZZ9.99-.
      * File status and open/closed flags for the master files
       01  WS-MAST-STATUS        PIC XX.
           88  MAST-OK                 VALUE '00'.
           88  MAST-EOF                VALUE '10'.
       01  WS-MAST-OPEN-FLAG   PIC X   VALUE 'N'.
           88  MAST-IS-OPEN            VALUE 'Y'.
           88  MAST-IS-CLOSED          VALUE 'N'.
       01  WS-INTMAST-STATUS     PIC XX.
           88  INTMAST-OK              VALUE '00'.
           88  INTMAST-EOF             VALUE '10'.
       01  WS-INTMAST-OPEN-FLAG PIC X   VALUE 'N'.
           88  INTMAST-IS-OPEN         VALUE 'Y'.
           88  INTMAST-IS-CLOSED       VALUE 'N'.
       PROCEDURE DIVISION.
       0000-MAIN.
           PERFORM 1000-INITIALIZE
           PERFORM 2000-PROCESS UNTIL END-OF-FILE
           PERFORM 3000-TERMINATE
           STOP RUN
           .
      * Start of run: date, tables, files, first account
       1000-INITIALIZE.
           PERFORM 1100-READ-PARMS
           PERFORM 1200-LOAD-RATES
           PERFORM 1250-LOAD-BRANCHES
           SET NOT-END-OF-FILE TO TRUE
           OPEN INPUT MAST-FILE
           IF NOT MAST-OK
               DISPLAY 'MTHEND: ERROR OPENING MASTER FILE, STATUS = '
                       WS-MAST-STATUS
               PERFORM 9999-ABEND
           END-IF
           SET MAST-IS-OPEN TO TRUE
           OPEN OUTPUT INTMAST-FILE
           IF NOT INTMAST-OK
               DISPLAY 'MTHEND: ERROR OPENING INTMAST FILE, STATUS = '
                       WS-INTMAST-STATUS
               PERFORM 9999-ABEND
           END-IF
           SET INTMAST-IS-OPEN TO TRUE
           PERFORM 8000-READ-MASTER
           .
      * Reads and checks the month-end business date
       1100-READ-PARMS.
           OPEN INPUT PARM-FILE
           IF NOT PARM-OK
               DISPLAY 'MTHEND: ERROR OPENING PARMS, STATUS = '
                       WS-PARM-STATUS
               PERFORM 9999-ABEND
           END-IF
           SET PARM-IS-OPEN TO TRUE
           READ PARM-FILE
           IF NOT PARM-OK OR PARM-MONTH-END IS NOT NUMERIC
              OR FUNCTION TEST-DATE-YYYYMMDD(PARM-MONTH-END) NOT = 0
               DISPLAY 'MTHEND: INVALID OR MISSING MONTH-END DATE'
               PERFORM 9999-ABEND
           END-IF
           MOVE PARM-MONTH-END TO WS-MONTH-END
           CLOSE PARM-FILE
           SET PARM-IS-CLOSED TO TRUE
           COMPUTE WS-NEXT-DAY = FUNCTION DATE-OF-INTEGER
                   (FUNCTION INTEGER-OF-DATE(WS-MONTH-END) + 1)
           IF FUNCTION MOD(WS-NEXT-DAY, 100) NOT = 1
               DISPLAY 'MTHEND: ' WS-MONTH-END
                       ' IS NOT THE LAST DAY OF A MONTH'
               PERFORM 9999-ABEND
           END-IF
           .
      * Loads RATES.DAT into the rate table
       1200-LOAD-RATES.
           OPEN INPUT RATE-FILE
           IF NOT RATE-OK
               DISPLAY 'MTHEND: ERROR OPENING RATES, STATUS = '
                       WS-RATE-STATUS
               PERFORM 9999-ABEND
           END-IF
           SET RATE-IS-OPEN TO TRUE
           MOVE 0 TO WS-RATE-COUNT
           READ RATE-FILE
           PERFORM UNTIL RATE-EOF
               IF NOT RATE-OK
                   DISPLAY 'MTHEND: ERROR READING RATES, STATUS = '
                           WS-RATE-STATUS
                   PERFORM 9999-ABEND
               END-IF
               IF WS-RATE-COUNT = WS-RATE-MAX
                   DISPLAY 'MTHEND: RATE TABLE FULL, MORE THAN '
                           WS-RATE-MAX ' RATES'
                   PERFORM 9999-ABEND
               END-IF
               ADD 1 TO WS-RATE-COUNT
               MOVE RR-ACC-TYPE    TO RT-ACC-TYPE(WS-RATE-COUNT)
               MOVE RR-MAX-BALANCE TO RT-MAX-BALANCE(WS-RATE-COUNT)
               MOVE RR-RATE        TO RT-RATE(WS-RATE-COUNT)
               READ RATE-FILE
           END-PERFORM
           CLOSE RATE-FILE
           SET RATE-IS-CLOSED TO TRUE
           IF WS-RATE-COUNT = 0
               DISPLAY 'MTHEND: RATE FILE IS EMPTY'
               PERFORM 9999-ABEND
           END-IF
           .
      * Loads BRANCHES.DAT, which must be in ascending code order
       1250-LOAD-BRANCHES.
           OPEN INPUT BRANCH-FILE
           IF NOT BRANCH-OK
               DISPLAY 'MTHEND: ERROR OPENING BRANCHES, STATUS = '
                       WS-BRANCH-STATUS
               PERFORM 9999-ABEND
           END-IF
           SET BRANCH-IS-OPEN TO TRUE
           MOVE 0          TO WS-BRANCH-COUNT
           MOVE LOW-VALUES TO WS-PREV-BRANCH
           READ BRANCH-FILE
           PERFORM UNTIL BRANCH-EOF
               IF NOT BRANCH-OK
                   DISPLAY 'MTHEND: ERROR READING BRANCHES, STATUS = '
                           WS-BRANCH-STATUS
                   PERFORM 9999-ABEND
               END-IF
               IF BF-CODE NOT > WS-PREV-BRANCH
                   DISPLAY 'MTHEND: BRANCHES OUT OF ORDER AT ' BF-CODE
                   PERFORM 9999-ABEND
               END-IF
               IF WS-BRANCH-COUNT = WS-BRANCH-MAX
                   DISPLAY 'MTHEND: BRANCH TABLE FULL'
                   PERFORM 9999-ABEND
               END-IF
               ADD 1 TO WS-BRANCH-COUNT
               MOVE BF-CODE TO BR-CODE(WS-BRANCH-COUNT)
               MOVE BF-NAME TO BR-NAME(WS-BRANCH-COUNT)
               MOVE BF-CODE TO WS-PREV-BRANCH
               READ BRANCH-FILE
           END-PERFORM
           CLOSE BRANCH-FILE
           IF WS-BRANCH-COUNT = 0
               DISPLAY 'MTHEND: BRANCH FILE IS EMPTY'
               PERFORM 9999-ABEND
           END-IF
           SET BRANCH-IS-CLOSED TO TRUE
           .
       1910-TRY-RATE.
           PERFORM 4100-FIND-RATE
           MOVE WS-LOOKUP-BALANCE TO WS-BAL-ED
           MOVE WS-ANNUAL-RATE    TO WS-RATE-ED
           IF RATE-FOUND
               DISPLAY 'RATE   ' WS-LOOKUP-TYPE ' ' WS-BAL-ED
                       ' -> ' WS-RATE-ED ' %'
           ELSE
               DISPLAY 'RATE   ' WS-LOOKUP-TYPE ' ' WS-BAL-ED
                       ' -> NOT FOUND'
           END-IF
           .
       1920-TRY-BRANCH.
           PERFORM 4200-FIND-BRANCH
           DISPLAY 'BRANCH ' WS-LOOKUP-BRANCH ' -> ' WS-BRANCH-NAME
           .
      * One account: calculate and post interest, write it out
       2000-PROCESS.
           PERFORM 2100-CALC-INTEREST
           PERFORM 2200-POST-INTEREST
           PERFORM 8200-WRITE-INTMAST
           PERFORM 8000-READ-MASTER
           .
      * Finds the rate and calls INTCALC
       2100-CALC-INTEREST.
           MOVE ACC-TYPE    TO WS-LOOKUP-TYPE
           MOVE ACC-BALANCE TO WS-LOOKUP-BALANCE
           PERFORM 4100-FIND-RATE
           IF RATE-NOT-FOUND
               DISPLAY 'MTHEND: WARNING, NO RATE FOR ACCOUNT '
                       ACC-NUMBER ' TYPE ' ACC-TYPE
               ADD 1 TO WS-WARNINGS
               MOVE 0 TO IP-INTEREST
           ELSE
               MOVE ACC-BALANCE    TO IP-BALANCE
               MOVE WS-ANNUAL-RATE TO IP-ANNUAL-RATE
               MOVE WS-ME-DAY      TO IP-DAYS
               CALL 'INTCALC' USING INT-PARMS
               IF NOT IP-OK
                   DISPLAY 'MTHEND: INTCALC STATUS ' IP-STATUS
                           ' FOR ACCOUNT ' ACC-NUMBER
                   PERFORM 9999-ABEND
               END-IF
           END-IF
           .
      * Adds the interest (positive or negative) to the balance
       2200-POST-INTEREST.
           ADD IP-INTEREST TO ACC-BALANCE
               ON SIZE ERROR
                   DISPLAY 'MTHEND: BALANCE OVERFLOW, ACCOUNT '
                           ACC-NUMBER
                   PERFORM 9999-ABEND
           END-ADD
           EVALUATE TRUE
               WHEN IP-INTEREST > 0
                   ADD IP-INTEREST TO WS-INT-CREDITED
               WHEN IP-INTEREST < 0
                   SUBTRACT IP-INTEREST FROM WS-INT-CHARGED
           END-EVALUATE
           .
      * Closes the files, shows the totals, sets the return code
       3000-TERMINATE.
           CLOSE MAST-FILE
           SET MAST-IS-CLOSED TO TRUE
           CLOSE INTMAST-FILE
           SET INTMAST-IS-CLOSED TO TRUE
           IF NOT MAST-OK OR NOT INTMAST-OK
               DISPLAY 'MTHEND: ERROR CLOSING FILES, STATUS = '
                       WS-MAST-STATUS ' / ' WS-INTMAST-STATUS
               PERFORM 9999-ABEND
           END-IF
           MOVE WS-MONTH-END        TO WS-MONTH-END-ED
           DISPLAY 'MTHEND: MONTH-END DATE    : ' WS-MONTH-END-ED
           MOVE WS-ACCOUNTS-READ    TO WS-COUNT-ED
           DISPLAY 'MTHEND: ACCOUNTS READ     : ' WS-COUNT-ED
           MOVE WS-ACCOUNTS-WRITTEN TO WS-COUNT-ED
           DISPLAY 'MTHEND: ACCOUNTS WRITTEN  : ' WS-COUNT-ED
           MOVE WS-WARNINGS         TO WS-COUNT-ED
           DISPLAY 'MTHEND: WARNINGS          : ' WS-COUNT-ED
           MOVE WS-INT-CREDITED     TO WS-AMOUNT-ED
           DISPLAY 'MTHEND: INTEREST CREDITED : ' WS-AMOUNT-ED
           MOVE WS-INT-CHARGED      TO WS-AMOUNT-ED
           DISPLAY 'MTHEND: INTEREST CHARGED  : ' WS-AMOUNT-ED
           IF WS-WARNINGS > 0
               MOVE 4 TO RETURN-CODE
           ELSE
               MOVE 0 TO RETURN-CODE
           END-IF
           .
      * Finds the rate for WS-LOOKUP-TYPE and WS-LOOKUP-BALANCE
       4100-FIND-RATE.
           SET RATE-NOT-FOUND TO TRUE
           MOVE 0 TO WS-ANNUAL-RATE
           SET RT-IDX TO 1
           SEARCH WS-RATE-ENTRY
               AT END
                   SET RATE-NOT-FOUND TO TRUE
               WHEN RT-ACC-TYPE(RT-IDX) = WS-LOOKUP-TYPE
                AND WS-LOOKUP-BALANCE <= RT-MAX-BALANCE(RT-IDX)
                   MOVE RT-RATE(RT-IDX) TO WS-ANNUAL-RATE
                   SET RATE-FOUND TO TRUE
           END-SEARCH
           .
      * Finds the name of branch WS-LOOKUP-BRANCH (binary search)
       4200-FIND-BRANCH.
           SEARCH ALL WS-BRANCH-ENTRY
               AT END
                   MOVE 'UNKNOWN BRANCH' TO WS-BRANCH-NAME
               WHEN BR-CODE(BR-IDX) = WS-LOOKUP-BRANCH
                   MOVE BR-NAME(BR-IDX) TO WS-BRANCH-NAME
           END-SEARCH
           .
      * Reads the next account
       8000-READ-MASTER.
           READ MAST-FILE
           EVALUATE TRUE
               WHEN MAST-OK
                   ADD 1 TO WS-ACCOUNTS-READ
               WHEN MAST-EOF
                   SET END-OF-FILE TO TRUE
               WHEN OTHER
                   DISPLAY 'MTHEND: ERROR READING MASTER FILE, '
                           'STATUS = ' WS-MAST-STATUS
                   PERFORM 9999-ABEND
           END-EVALUATE
           .
      * Writes the account, with interest posted, to INTMAST
       8200-WRITE-INTMAST.
           WRITE INTMAST-REC FROM ACC-REC
           IF NOT INTMAST-OK
               DISPLAY 'MTHEND: ERROR WRITING INTMAST, STATUS = '
                       WS-INTMAST-STATUS
               PERFORM 9999-ABEND
           END-IF
           ADD 1 TO WS-ACCOUNTS-WRITTEN
           .
      * Abnormal end: closes whatever is open, sets RC 12 and stops
       9999-ABEND.
           IF PARM-IS-OPEN
               CLOSE PARM-FILE
               SET PARM-IS-CLOSED TO TRUE
           END-IF
           IF RATE-IS-OPEN
               CLOSE RATE-FILE
               SET RATE-IS-CLOSED TO TRUE
           END-IF
           IF BRANCH-IS-OPEN
               CLOSE BRANCH-FILE
               SET BRANCH-IS-CLOSED TO TRUE
           END-IF
           IF MAST-IS-OPEN
               CLOSE MAST-FILE
               SET MAST-IS-CLOSED TO TRUE
           END-IF
           IF INTMAST-IS-OPEN
               CLOSE INTMAST-FILE
               SET INTMAST-IS-CLOSED TO TRUE
           END-IF
           MOVE 12 TO RETURN-CODE
           DISPLAY 'MTHEND: ABNORMAL END, RC = 12'
           STOP RUN
           .
