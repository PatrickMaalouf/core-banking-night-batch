       IDENTIFICATION DIVISION.
       PROGRAM-ID. TRNVALID.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT TRANS-FILE ASSIGN TO 'data/TRANS.DAT'
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-TRANS-STATUS.
           SELECT VALID-FILE ASSIGN TO 'out/VALID.DAT'
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-VALID-STATUS.
           SELECT REJECT-FILE ASSIGN TO 'out/REJECTS.DAT'
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-REJECT-STATUS.
       DATA DIVISION.
       FILE SECTION.
       FD  TRANS-FILE.
       01  TRANS-REC.
           05  TR-ID           PIC 9(8).
           05  TR-ACCOUNT      PIC 9(10).
           05  TR-TYPE         PIC X(2).
               88 TR-TYPE-VALID VALUE 'DP' 'WD' 'TF' 'FE' 'IN'.
               88  TR-DEPOSIT          VALUE 'DP'.
               88  TR-WITHDRAWAL       VALUE 'WD'.
               88  TR-TRANSFER         VALUE 'TF'.
               88  TR-FEE              VALUE 'FE'.
               88  TR-INTEREST         VALUE 'IN'.
           05  TR-AMOUNT       PIC 9(9)V99.
           05  TR-DATE         PIC 9(8).
           05  TR-DATE-PARTS   REDEFINES TR-DATE.
               10  TR-YEAR     PIC 9(4).
               10  TR-MONTH    PIC 99.
                   88  TR-MONTH-VALID      VALUE 1 THRU 12.
               10  TR-DAY      PIC 99.
           05  TR-CHANNEL      PIC X(3).
               88  TR-CHANNEL-VALID    VALUE 'ATM' 'BRN' 'WEB' 'MOB'.
               88  TR-ATM              VALUE 'ATM'.
           05  TR-TARGET       PIC 9(10).
       FD  VALID-FILE.
       01  VALID-REC           PIC X(52).
       FD  REJECT-FILE.
       01  REJECT-REC          PIC X(87).
       WORKING-STORAGE SECTION.
       01  WS-TRANS-STATUS     PIC XX.
           88  TRANS-OK                VALUE '00'.
           88  TRANS-EOF               VALUE '10'.
       01  WS-VALID-STATUS     PIC XX.
           88  VALID-OK                VALUE '00'.

       01  WS-TRANS-OPEN-FLAG  PIC X   VALUE 'N'.
           88  TRANS-IS-OPEN           VALUE 'Y'.
           88  TRANS-IS-CLOSED         VALUE 'N'.
       01  WS-VALID-OPEN-FLAG  PIC X   VALUE 'N'.
           88  VALID-IS-OPEN           VALUE 'Y'.
           88  VALID-IS-CLOSED         VALUE 'N'.

       01  WS-READ-COUNT       PIC 9(7)    VALUE 0.
       01  WS-VALID-COUNT      PIC 9(7)    VALUE 0.
       01  WS-COUNT-ED         PIC Z,ZZZ,ZZ9.
       
       01 WS-EOF-FLAG PIC X VALUE 'N'.
           88 END-OF-FILE VALUE 'Y'.
           88 NOT-END-OF-FILE VALUE 'N'.
       
       01 WS-REJECT-STATUS     PIC XX.
           88  REJECT-OK               VALUE '00'.
       01  WS-REJECT-OPEN-FLAG PIC X   VALUE 'N'.
           88  REJECT-IS-OPEN          VALUE 'Y'.
           88  REJECT-IS-CLOSED        VALUE 'N'.

       01  WS-REJECT-CODE      PIC X(3).
           88  RECORD-IS-VALID         VALUE SPACES.
       01  WS-REJECT-DESC      PIC X(30).
       01  WS-REJECT-COUNT     PIC 9(7)    VALUE 0.

       01  WS-REJECT-LINE.
           05  RL-TRANS        PIC X(52).
           05  FILLER          PIC X(1)    VALUE SPACES.
           05  RL-CODE         PIC X(3).
           05  FILLER          PIC X(1)    VALUE SPACES.
           05  RL-DESC         PIC X(30). 

       01  WS-DAYS-IN-MONTH    PIC 99.
       01  WS-LEAP-FLAG        PIC X.
           88  IS-LEAP-YEAR            VALUE 'Y'.
           88  NOT-LEAP-YEAR           VALUE 'N'.

       01  WS-RUN-DATE         PIC 9(8).
       01  WS-ATM-LIMIT        PIC 9(9)V99   VALUE 1000.00.

       PROCEDURE DIVISION.
       0000-MAIN.
           PERFORM 1000-INITIALIZE
           PERFORM 2000-PROCESS UNTIL END-OF-FILE
           PERFORM 3000-TERMINATE
           STOP RUN
           .
      *Opens both files and reads the first transaction
       1000-INITIALIZE.
           SET NOT-END-OF-FILE TO TRUE
           MOVE FUNCTION CURRENT-DATE(1:8) TO WS-RUN-DATE
           OPEN INPUT TRANS-FILE
           IF NOT TRANS-OK
               DISPLAY 'TRNVALID: ERROR OPENING TRANSACTION FILE, '
                       'STATUS = ' WS-TRANS-STATUS
               PERFORM 9999-ABEND
           END-IF
           SET TRANS-IS-OPEN TO TRUE
           OPEN OUTPUT VALID-FILE
           IF NOT VALID-OK
               DISPLAY 'TRNVALID: ERROR OPENING VALID FILE, '
                       'STATUS = ' WS-VALID-STATUS
               PERFORM 9999-ABEND
           END-IF
           SET VALID-IS-OPEN TO TRUE
                      OPEN OUTPUT REJECT-FILE
           IF NOT REJECT-OK
               DISPLAY 'TRNVALID: ERROR OPENING REJECT FILE, '
                       'STATUS = ' WS-REJECT-STATUS
               PERFORM 9999-ABEND
           END-IF
           SET REJECT-IS-OPEN TO TRUE
           PERFORM 8000-READ-TRANS
           .
      *Validates one transaction and writes it to VALID or REJECTS
       2000-PROCESS.
           ADD 1 TO WS-READ-COUNT
           PERFORM 2100-VALIDATE
           IF RECORD-IS-VALID
               PERFORM 8100-WRITE-VALID
           ELSE
               PERFORM 8200-WRITE-REJECT
           END-IF
           PERFORM 8000-READ-TRANS
           .
      * Applies the rules in order; the first rule that fails wins
       2100-VALIDATE.
           MOVE SPACES TO WS-REJECT-CODE
           MOVE SPACES TO WS-REJECT-DESC
           IF RECORD-IS-VALID
               PERFORM 2110-CHECK-ACCOUNT
           END-IF
           IF RECORD-IS-VALID
               PERFORM 2120-CHECK-TYPE
           END-IF
           IF RECORD-IS-VALID
               PERFORM 2130-CHECK-AMOUNT
           END-IF
           IF RECORD-IS-VALID
               PERFORM 2140-CHECK-DATE
           END-IF
           IF RECORD-IS-VALID
               PERFORM 2150-CHECK-FUTURE-DATE
           END-IF
           IF RECORD-IS-VALID
               PERFORM 2160-CHECK-TRANSFER
           END-IF
           IF RECORD-IS-VALID
               PERFORM 2170-CHECK-ATM-LIMIT
           END-IF
           IF RECORD-IS-VALID
               PERFORM 2180-CHECK-CHANNEL
           END-IF
           .
      * R01: the account number must be numeric and not zero
       2110-CHECK-ACCOUNT.
           IF TR-ACCOUNT = 0
               MOVE 'R01' TO WS-REJECT-CODE
               MOVE 'ACCOUNT NUMBER IS ZERO' TO WS-REJECT-DESC
           END-IF
           IF TR-ACCOUNT IS NOT NUMERIC
               MOVE 'R01' TO WS-REJECT-CODE
               MOVE 'ACCOUNT NUMBER IS NOT NUMERIC' TO WS-REJECT-DESC
           END-IF
           .
      * R02: the transaction type must be one of the five known types
       2120-CHECK-TYPE.
           IF NOT TR-TYPE-VALID
               MOVE 'R02' TO WS-REJECT-CODE
               MOVE 'UNKNOWN TRANSACTION TYPE' TO WS-REJECT-DESC
           END-IF
           .
      * R03: the amount must be numeric and not zero
       2130-CHECK-AMOUNT.
           IF TR-AMOUNT = 0
               MOVE 'R03' TO WS-REJECT-CODE
               MOVE 'AMOUNT IS ZERO' TO WS-REJECT-DESC
           END-IF
           IF TR-AMOUNT IS NOT NUMERIC
               MOVE 'R03' TO WS-REJECT-CODE
               MOVE 'AMOUNT IS NOT NUMERIC' TO WS-REJECT-DESC
           END-IF
           .
      * R04: the date must be a real calendar date
       2140-CHECK-DATE.
           EVALUATE TRUE
               WHEN TR-DATE IS NOT NUMERIC
                   MOVE 'R04'              TO WS-REJECT-CODE
                   MOVE 'DATE NOT NUMERIC' TO WS-REJECT-DESC
               WHEN NOT TR-MONTH-VALID
                   MOVE 'R04'              TO WS-REJECT-CODE
                   MOVE 'INVALID MONTH'    TO WS-REJECT-DESC
               WHEN OTHER
                   PERFORM 2141-SET-DAYS-IN-MONTH
                   IF TR-DAY < 1 OR TR-DAY > WS-DAYS-IN-MONTH
                       MOVE 'R04'          TO WS-REJECT-CODE
                       MOVE 'INVALID DAY'  TO WS-REJECT-DESC
                   END-IF
           END-EVALUATE
           IF RECORD-IS-VALID
              AND FUNCTION TEST-DATE-YYYYMMDD(TR-DATE) NOT = 0
               DISPLAY 'DATE CHECK DISAGREES: ' TR-ID ' ' TR-DATE
           END-IF
           .
      * Sets WS-DAYS-IN-MONTH for TR-MONTH and TR-YEAR
       2141-SET-DAYS-IN-MONTH.
           EVALUATE TR-MONTH
               WHEN 4
               WHEN 6
               WHEN 9
               WHEN 11
                   MOVE 30 TO WS-DAYS-IN-MONTH
               WHEN 2
                   PERFORM 2145-SET-LEAP-YEAR
                   IF IS-LEAP-YEAR
                       MOVE 29 TO WS-DAYS-IN-MONTH
                   ELSE
                       MOVE 28 TO WS-DAYS-IN-MONTH
                   END-IF
               WHEN OTHER
                   MOVE 31 TO WS-DAYS-IN-MONTH
           END-EVALUATE
           .
      * Sets WS-LEAP-FLAG for TR-YEAR
       2145-SET-LEAP-YEAR.
           EVALUATE TRUE
               WHEN FUNCTION MOD(TR-YEAR, 400) = 0
                   SET IS-LEAP-YEAR  TO TRUE
               WHEN FUNCTION MOD(TR-YEAR, 100) = 0
                   SET NOT-LEAP-YEAR TO TRUE
               WHEN FUNCTION MOD(TR-YEAR, 4) = 0
                   SET IS-LEAP-YEAR  TO TRUE
               WHEN OTHER
                   SET NOT-LEAP-YEAR TO TRUE
           END-EVALUATE
           .
      * R05: the transaction date cannot be later than today
       2150-CHECK-FUTURE-DATE.
           IF TR-DATE > WS-RUN-DATE
               MOVE 'R05'                TO WS-REJECT-CODE
               MOVE 'DATE IN THE FUTURE' TO WS-REJECT-DESC
           END-IF
           .
      * R06: a transfer needs a valid target that differs from the source
       2160-CHECK-TRANSFER.
           IF TR-TRANSFER
               EVALUATE TRUE
                   WHEN TR-TARGET IS NOT NUMERIC
                       MOVE 'R06'      TO WS-REJECT-CODE
                       MOVE 'TARGET ACCOUNT NOT NUMERIC'
                                       TO WS-REJECT-DESC
                   WHEN TR-TARGET = ZERO
                       MOVE 'R06'      TO WS-REJECT-CODE
                       MOVE 'TRANSFER WITHOUT TARGET'
                                       TO WS-REJECT-DESC
                   WHEN TR-TARGET = TR-ACCOUNT
                       MOVE 'R06'      TO WS-REJECT-CODE
                       MOVE 'TRANSFER TO SAME ACCOUNT'
                                       TO WS-REJECT-DESC
               END-EVALUATE
           END-IF
           .
      * R07: an ATM withdrawal cannot be over the ATM limit
       2170-CHECK-ATM-LIMIT.
           IF TR-WITHDRAWAL AND TR-ATM
              AND TR-AMOUNT > WS-ATM-LIMIT
               MOVE 'R07'                       TO WS-REJECT-CODE
               MOVE 'ATM WITHDRAWAL OVER LIMIT' TO WS-REJECT-DESC
           END-IF
           .
      * R08: the channel must be one of the four known channels
       2180-CHECK-CHANNEL.
           IF NOT TR-CHANNEL-VALID
               MOVE 'R08' TO WS-REJECT-CODE
               MOVE 'UNKNOWN CHANNEL' TO WS-REJECT-DESC
           END-IF
           .
      *Closes the file and shows the counts
       3000-TERMINATE.
           CLOSE TRANS-FILE
           SET TRANS-IS-CLOSED TO TRUE
           CLOSE VALID-FILE
           SET VALID-IS-CLOSED TO TRUE
           IF NOT TRANS-OK OR NOT VALID-OK
               DISPLAY 'TRNVALID: ERROR CLOSING FILES, STATUS = '
                       WS-TRANS-STATUS ' / ' WS-VALID-STATUS
               PERFORM 9999-ABEND
           END-IF
           CLOSE REJECT-FILE
           SET REJECT-IS-CLOSED TO TRUE
           IF NOT TRANS-OK OR NOT VALID-OK OR NOT REJECT-OK
               DISPLAY 'TRNVALID: ERROR CLOSING FILES, STATUS = '
                       WS-TRANS-STATUS ' / ' WS-VALID-STATUS
                       ' / ' WS-REJECT-STATUS
               PERFORM 9999-ABEND
           END-IF
           MOVE WS-READ-COUNT  TO WS-COUNT-ED
           DISPLAY 'TRNVALID: RECORDS READ    : ' WS-COUNT-ED
           MOVE WS-VALID-COUNT TO WS-COUNT-ED
           DISPLAY 'TRNVALID: RECORDS VALID : ' WS-COUNT-ED
           MOVE WS-REJECT-COUNT TO WS-COUNT-ED
           DISPLAY 'TRNVALID: RECORDS REJECTED: ' WS-COUNT-ED
           .
      
      *Reads the next transaction and checks the file status
       8000-READ-TRANS.
           READ TRANS-FILE
           EVALUATE TRUE
               WHEN TRANS-OK
                   CONTINUE
               WHEN TRANS-EOF
                   SET END-OF-FILE TO TRUE
               WHEN OTHER
                   DISPLAY 'TRNVALID: ERROR READING TRANSACTION FILE, '
                           'STATUS = ' WS-TRANS-STATUS
                   PERFORM 9999-ABEND
           END-EVALUATE
           .
      *Writes the current transaction to the valid file
       8100-WRITE-VALID.
           WRITE VALID-REC FROM TRANS-REC
           IF NOT VALID-OK
               DISPLAY 'TRNVALID: ERROR WRITING VALID FILE, '
                       'STATUS = ' WS-VALID-STATUS
               PERFORM 9999-ABEND
           END-IF
           ADD 1 TO WS-VALID-COUNT
           .
      * Writes the current transaction and its reason to REJECTS
       8200-WRITE-REJECT.
           MOVE TRANS-REC      TO RL-TRANS
           MOVE WS-REJECT-CODE TO RL-CODE
           MOVE WS-REJECT-DESC TO RL-DESC
           WRITE REJECT-REC FROM WS-REJECT-LINE
           IF NOT REJECT-OK
               DISPLAY 'TRNVALID: ERROR WRITING REJECT FILE, '
                       'STATUS = ' WS-REJECT-STATUS
               PERFORM 9999-ABEND
           END-IF
           ADD 1 TO WS-REJECT-COUNT
           .
      * Abnormal end: closes whatever is open, sets RC 12 and stops
       9999-ABEND.
           IF TRANS-IS-OPEN
               CLOSE TRANS-FILE
               SET TRANS-IS-CLOSED TO TRUE
           END-IF
           IF VALID-IS-OPEN
               CLOSE VALID-FILE
               SET VALID-IS-CLOSED TO TRUE
           END-IF
           IF REJECT-IS-OPEN
               CLOSE REJECT-FILE
               SET REJECT-IS-CLOSED TO TRUE
           END-IF
           MOVE 12 TO RETURN-CODE
           DISPLAY 'TRNVALID: ABNORMAL END, RC = 12'
           STOP RUN
           .
