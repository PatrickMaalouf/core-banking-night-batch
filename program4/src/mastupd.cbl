       IDENTIFICATION DIVISION.
       PROGRAM-ID. MASTUPD.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT MAST-FILE ASSIGN TO 'data/ACCOUNTS.DAT'
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-MAST-STATUS.
           SELECT TRANS-FILE ASSIGN TO 'data/VALID.DAT'
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-TRANS-STATUS.
           SELECT NEWMAST-FILE ASSIGN TO 'out/NEWMAST.DAT'
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-NEWMAST-STATUS.
       DATA DIVISION.
       FILE SECTION.
       FD  MAST-FILE.
           COPY ACCREC.
       FD  TRANS-FILE.
           COPY TRANSREC.
       FD  NEWMAST-FILE.
       01  NEWMAST-REC         PIC X(64).
       WORKING-STORAGE SECTION.
       01  WS-MAST-STATUS      PIC XX.
           88  MAST-OK                 VALUE '00'.
           88  MAST-EOF                VALUE '10'.
       01  WS-TRANS-STATUS     PIC XX.
           88  TRANS-OK                VALUE '00'.
           88  TRANS-EOF               VALUE '10'.
       01  WS-NEWMAST-STATUS   PIC XX.
           88  NEWMAST-OK              VALUE '00'.

       01  WS-MAST-OPEN-FLAG   PIC X   VALUE 'N'.
           88  MAST-IS-OPEN            VALUE 'Y'.
           88  MAST-IS-CLOSED          VALUE 'N'.
       01  WS-TRANS-OPEN-FLAG  PIC X   VALUE 'N'.
           88  TRANS-IS-OPEN           VALUE 'Y'.
           88  TRANS-IS-CLOSED         VALUE 'N'.
       01  WS-NEWMAST-OPEN-FLAG PIC X  VALUE 'N'.
           88  NEWMAST-IS-OPEN         VALUE 'Y'.
           88  NEWMAST-IS-CLOSED       VALUE 'N'.

       01  WS-MAST-KEY         PIC X(10).
       01  WS-TRAN-KEY         PIC X(10).

       01  WS-MAST-READ        PIC 9(7)    VALUE 0.
       01  WS-MAST-WRITTEN     PIC 9(7)    VALUE 0.
       01  WS-TRANS-READ       PIC 9(7)    VALUE 0.
       01  WS-MATCHED          PIC 9(7)    VALUE 0.
       01  WS-UNMATCHED        PIC 9(7)    VALUE 0.
       01  WS-COUNT-ED         PIC Z,ZZZ,ZZ9.
       01  WS-TOTAL-CREDITS    PIC 9(11)V99 VALUE 0.
       01  WS-TOTAL-DEBITS     PIC 9(11)V99 VALUE 0.
       01  WS-AMOUNT-ED        PIC ZZ,ZZZ,ZZZ,ZZ9.99.
       01  WS-TOTAL-TF-OUT     PIC 9(11)V99 VALUE 0.
       01  WS-TOTAL-TF-IN      PIC 9(11)V99 VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           PERFORM 1000-INITIALIZE
           PERFORM 2000-PROCESS
               UNTIL WS-MAST-KEY = HIGH-VALUES
                 AND WS-TRAN-KEY = HIGH-VALUES
           PERFORM 3000-TERMINATE
           STOP RUN
           .
      * Opens the three files and reads the first record of each input
       1000-INITIALIZE.
           OPEN INPUT MAST-FILE
           IF NOT MAST-OK
               DISPLAY 'MASTUPD: ERROR OPENING MASTER FILE, '
                       'STATUS = ' WS-MAST-STATUS
               PERFORM 9999-ABEND
           END-IF
           SET MAST-IS-OPEN TO TRUE
           OPEN INPUT TRANS-FILE
           IF NOT TRANS-OK
               DISPLAY 'MASTUPD: ERROR OPENING TRANSACTION FILE, '
                       'STATUS = ' WS-TRANS-STATUS
               PERFORM 9999-ABEND
           END-IF
           SET TRANS-IS-OPEN TO TRUE
           OPEN OUTPUT NEWMAST-FILE
           IF NOT NEWMAST-OK
               DISPLAY 'MASTUPD: ERROR OPENING NEW MASTER FILE, '
                       'STATUS = ' WS-NEWMAST-STATUS
               PERFORM 9999-ABEND
           END-IF
           SET NEWMAST-IS-OPEN TO TRUE
           PERFORM 8000-READ-MASTER
           PERFORM 8100-READ-TRANS
           .
      * Balance line: compares the two keys and takes one of 3 actions
       2000-PROCESS.
           EVALUATE TRUE
               WHEN WS-MAST-KEY < WS-TRAN-KEY
                   PERFORM 2100-WRITE-MASTER
                   PERFORM 8000-READ-MASTER
               WHEN WS-MAST-KEY = WS-TRAN-KEY
                   PERFORM 2200-APPLY-TRANS
                   PERFORM 8100-READ-TRANS
               WHEN OTHER
                   PERFORM 2300-UNMATCHED-TRANS
                   PERFORM 8100-READ-TRANS
           END-EVALUATE
           .
      * No (more) transactions for this account: write it out
       2100-WRITE-MASTER.
           PERFORM 8200-WRITE-NEWMAST
           .
      * Applies one transaction to the account in memory
       2200-APPLY-TRANS.
           ADD 1 TO WS-MATCHED
           EVALUATE TRUE
               WHEN TR-DEPOSIT
               WHEN TR-INTEREST
                   ADD TR-AMOUNT TO ACC-BALANCE
                       ON SIZE ERROR
                           PERFORM 2290-BALANCE-OVERFLOW
                   END-ADD
                   ADD TR-AMOUNT TO WS-TOTAL-CREDITS
               WHEN TR-WITHDRAWAL
               WHEN TR-FEE
                   SUBTRACT TR-AMOUNT FROM ACC-BALANCE
                       ON SIZE ERROR
                           PERFORM 2290-BALANCE-OVERFLOW
                   END-SUBTRACT
                   ADD TR-AMOUNT TO WS-TOTAL-DEBITS
               WHEN TR-TRANSFER
                   SUBTRACT TR-AMOUNT FROM ACC-BALANCE
                       ON SIZE ERROR
                           PERFORM 2290-BALANCE-OVERFLOW
                   END-SUBTRACT
                   ADD TR-AMOUNT TO WS-TOTAL-TF-OUT
               WHEN TR-TRANSFER-CREDIT
                   ADD TR-AMOUNT TO ACC-BALANCE
                       ON SIZE ERROR
                           PERFORM 2290-BALANCE-OVERFLOW
                   END-ADD
                   ADD TR-AMOUNT TO WS-TOTAL-TF-IN
           END-EVALUATE
           .
      * A balance would exceed its field size: stop the run
       2290-BALANCE-OVERFLOW.
           DISPLAY 'MASTUPD: BALANCE OVERFLOW, ACCOUNT ' WS-MAST-KEY
                   ' TRANSACTION ' TR-ID
           PERFORM 9999-ABEND
           .
      * The transaction's account is not in the master file
       2300-UNMATCHED-TRANS.
           ADD 1 TO WS-UNMATCHED
           DISPLAY 'UNMATCHED ' TR-ID ' ' WS-TRAN-KEY
           .
      * Closes the files and shows the counts
       3000-TERMINATE.
           CLOSE MAST-FILE
           SET MAST-IS-CLOSED TO TRUE
           CLOSE TRANS-FILE
           SET TRANS-IS-CLOSED TO TRUE
           CLOSE NEWMAST-FILE
           SET NEWMAST-IS-CLOSED TO TRUE
           IF NOT MAST-OK OR NOT TRANS-OK OR NOT NEWMAST-OK
               DISPLAY 'MASTUPD: ERROR CLOSING FILES, STATUS = '
                       WS-MAST-STATUS ' / ' WS-TRANS-STATUS
                       ' / ' WS-NEWMAST-STATUS
               PERFORM 9999-ABEND
           END-IF
           MOVE WS-MAST-READ    TO WS-COUNT-ED
           DISPLAY 'MASTUPD: MASTERS READ      : ' WS-COUNT-ED
           MOVE WS-MAST-WRITTEN TO WS-COUNT-ED
           DISPLAY 'MASTUPD: MASTERS WRITTEN   : ' WS-COUNT-ED
           MOVE WS-TRANS-READ   TO WS-COUNT-ED
           DISPLAY 'MASTUPD: TRANSACTIONS READ : ' WS-COUNT-ED
           MOVE WS-MATCHED      TO WS-COUNT-ED
           DISPLAY 'MASTUPD: MATCHED           : ' WS-COUNT-ED
           MOVE WS-UNMATCHED    TO WS-COUNT-ED
           DISPLAY 'MASTUPD: UNMATCHED         : ' WS-COUNT-ED
           MOVE WS-TOTAL-TF-OUT TO WS-AMOUNT-ED
           DISPLAY 'MASTUPD: TRANSFERS OUT     : ' WS-AMOUNT-ED
           MOVE WS-TOTAL-TF-IN TO WS-AMOUNT-ED
           DISPLAY 'MASTUPD: TRANSFERS IN      : ' WS-AMOUNT-ED
           MOVE WS-TOTAL-CREDITS     TO WS-AMOUNT-ED
           DISPLAY 'MASTUPD: TOTAL CREDITS     : ' WS-AMOUNT-ED
           MOVE WS-TOTAL-DEBITS      TO WS-AMOUNT-ED
           DISPLAY 'MASTUPD: TOTAL DEBITS      : ' WS-AMOUNT-ED
           .
      * Reads the next master; at end of file the key is HIGH-VALUES
       8000-READ-MASTER.
           READ MAST-FILE
           EVALUATE TRUE
               WHEN MAST-OK
                   ADD 1 TO WS-MAST-READ
                   MOVE ACC-NUMBER TO WS-MAST-KEY
               WHEN MAST-EOF
                   MOVE HIGH-VALUES TO WS-MAST-KEY
               WHEN OTHER
                   DISPLAY 'MASTUPD: ERROR READING MASTER FILE, '
                           'STATUS = ' WS-MAST-STATUS
                   PERFORM 9999-ABEND
           END-EVALUATE
           .
      * Reads the next transaction; at end of file the key is HIGH-VALUES
       8100-READ-TRANS.
           READ TRANS-FILE
           EVALUATE TRUE
               WHEN TRANS-OK
                   ADD 1 TO WS-TRANS-READ
                   MOVE TR-ACCOUNT TO WS-TRAN-KEY
               WHEN TRANS-EOF
                   MOVE HIGH-VALUES TO WS-TRAN-KEY
               WHEN OTHER
                   DISPLAY 'MASTUPD: ERROR READING TRANSACTION FILE, '
                           'STATUS = ' WS-TRANS-STATUS
                   PERFORM 9999-ABEND
           END-EVALUATE
           .
      * Writes the current master record to the new master file
       8200-WRITE-NEWMAST.
           WRITE NEWMAST-REC FROM ACC-REC
           IF NOT NEWMAST-OK
               DISPLAY 'MASTUPD: ERROR WRITING NEW MASTER FILE, '
                       'STATUS = ' WS-NEWMAST-STATUS
               PERFORM 9999-ABEND
           END-IF
           ADD 1 TO WS-MAST-WRITTEN
           .
      * Abnormal end: closes whatever is open, sets RC 12 and stops
       9999-ABEND.
           IF MAST-IS-OPEN
               CLOSE MAST-FILE
               SET MAST-IS-CLOSED TO TRUE
           END-IF
           IF TRANS-IS-OPEN
               CLOSE TRANS-FILE
               SET TRANS-IS-CLOSED TO TRUE
           END-IF
           IF NEWMAST-IS-OPEN
               CLOSE NEWMAST-FILE
               SET NEWMAST-IS-CLOSED TO TRUE
           END-IF
           MOVE 12 TO RETURN-CODE
           DISPLAY 'MASTUPD: ABNORMAL END, RC = 12'
           STOP RUN
           .
