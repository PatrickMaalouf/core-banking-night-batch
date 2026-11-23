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
           SELECT OVD-FILE ASSIGN TO 'out/OVERDRAFT.RPT'
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-OVD-STATUS.
           SELECT AUDIT-FILE ASSIGN TO 'out/AUDIT.RPT'
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-AUD-STATUS.
       DATA DIVISION.
       FILE SECTION.
       FD  MAST-FILE.
           COPY ACCREC.
       FD  TRANS-FILE.
           COPY TRANSREC.
       FD  NEWMAST-FILE.
       01  NEWMAST-REC         PIC X(64).
       FD  OVD-FILE.
       01  OVD-REC             PIC X(100).
       FD  AUDIT-FILE.
       01  AUDIT-REC           PIC X(100).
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

       01  WS-OVD-STATUS       PIC XX.
           88  OVD-OK                  VALUE '00'.
       01  WS-OVD-OPEN-FLAG    PIC X   VALUE 'N'.
           88  OVD-IS-OPEN             VALUE 'Y'.
           88  OVD-IS-CLOSED           VALUE 'N'.

       01  WS-OVERDRAFT-LIMIT  PIC S9(8)V99  VALUE -500.00.
       01  WS-NEW-BALANCE      PIC S9(9)V99.
       01  WS-REFUSED-COUNT    PIC 9(7)      VALUE 0.
       01  WS-TOTAL-REFUSED    PIC 9(11)V99  VALUE 0.
       01  WS-OVD-REASON       PIC X(30).

       01  WS-OVD-LINE.
           05  OL-TRANS-ID     PIC 9(8).
           05  FILLER          PIC X(2)    VALUE SPACES.
           05  OL-ACCOUNT      PIC 9(10).
           05  FILLER          PIC X(2)    VALUE SPACES.
           05  OL-ACC-TYPE     PIC X(1).
           05  FILLER          PIC X(2)    VALUE SPACES.
           05  OL-TRANS-TYPE   PIC X(2).
           05  FILLER          PIC X(2)    VALUE SPACES.
           05  OL-AMOUNT       PIC ZZZ,ZZZ,ZZ9.99.
           05  FILLER          PIC X(2)    VALUE SPACES.
           05  OL-BALANCE      PIC ZZ,ZZZ,ZZ9.99-.
           05  FILLER          PIC X(2)    VALUE SPACES.
           05  OL-REASON       PIC X(30).

       01  WS-AUD-STATUS       PIC XX.
           88  AUD-OK                  VALUE '00'.
       01  WS-AUD-OPEN-FLAG    PIC X   VALUE 'N'.
           88  AUD-IS-OPEN             VALUE 'Y'.
           88  AUD-IS-CLOSED           VALUE 'N'.
       01  WS-TOUCHED-FLAG     PIC X   VALUE 'N'.
           88  ACCOUNT-TOUCHED         VALUE 'Y'.
           88  ACCOUNT-UNTOUCHED       VALUE 'N'.
       01  WS-ACCOUNTS-UPDATED PIC 9(7)    VALUE 0.
       01  WS-AUDIT-PRINT      PIC X(100).

       01  WS-AUD-ACC-LINE.
           05  FILLER          PIC X(8)    VALUE 'ACCOUNT '.
           05  AA-ACCOUNT      PIC 9(10).
           05  FILLER          PIC X(2)    VALUE SPACES.
           05  AA-NAME         PIC X(30).
           05  FILLER          PIC X(2)    VALUE SPACES.
           05  AA-TYPE         PIC X(1).
           05  FILLER          PIC X(4)    VALUE SPACES.
           05  FILLER          PIC X(17)   VALUE 'OPENING BALANCE'.
           05  AA-BALANCE      PIC ZZ,ZZZ,ZZ9.99-.

       01  WS-AUD-TRANS-LINE.
           05  FILLER          PIC X(4)    VALUE SPACES.
           05  AT-TRANS-ID     PIC 9(8).
           05  FILLER          PIC X(2)    VALUE SPACES.
           05  AT-TYPE         PIC X(2).
           05  FILLER          PIC X(2)    VALUE SPACES.
           05  AT-DESC         PIC X(14).
           05  AT-SIGN         PIC X(1).
           05  AT-AMOUNT       PIC ZZZ,ZZZ,ZZ9.99.
           05  FILLER          PIC X(2)    VALUE SPACES.
           05  AT-BALANCE      PIC ZZ,ZZZ,ZZ9.99-.
           05  FILLER          PIC X(2)    VALUE SPACES.
           05  AT-STATUS       PIC X(9).
           05  AT-REASON       PIC X(26).

       01  WS-AUD-CLOSE-LINE.
           05  FILLER          PIC X(32)   VALUE SPACES.
           05  FILLER          PIC X(17)   VALUE 'CLOSING BALANCE'.
           05  AC-BALANCE      PIC ZZ,ZZZ,ZZ9.99-.

       01  WS-AUD-UNMATCHED-LINE.
           05  FILLER          PIC X(19)   VALUE '*** NO SUCH ACCOUNT'.
           05  FILLER          PIC X(2)    VALUE SPACES.
           05  AU-ACCOUNT      PIC 9(10).
           05  FILLER          PIC X(2)    VALUE SPACES.
           05  AU-TRANS-ID     PIC 9(8).
           05  FILLER          PIC X(2)    VALUE SPACES.
           05  AU-TYPE         PIC X(2).
           05  AU-AMOUNT       PIC ZZZ,ZZZ,ZZ9.99.
           05  FILLER          PIC X(15)   VALUE '  NOT APPLIED'.

       01  WS-OLD-TOTAL        PIC S9(13)V99  VALUE 0.
       01  WS-NEW-TOTAL        PIC S9(13)V99  VALUE 0.
       01  WS-EXPECTED-TOTAL   PIC S9(13)V99.
       01  WS-SIGNED-ED        PIC Z,ZZZ,ZZZ,ZZZ,ZZ9.99-.
       01  WS-BALANCE-FLAG     PIC X          VALUE 'Y'.
           88  TOTALS-IN-BALANCE              VALUE 'Y'.
           88  TOTALS-OUT-OF-BALANCE          VALUE 'N'.
       PROCEDURE DIVISION.
       0000-MAIN.
           PERFORM 1000-INITIALIZE
           PERFORM 2000-PROCESS
               UNTIL WS-MAST-KEY = HIGH-VALUES
                 AND WS-TRAN-KEY = HIGH-VALUES
           PERFORM 3000-TERMINATE
           STOP RUN
           .
      * Opens the five files and reads the first record of each input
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
           OPEN OUTPUT OVD-FILE
           IF NOT OVD-OK
               DISPLAY 'MASTUPD: ERROR OPENING OVERDRAFT FILE, '
                       'STATUS = ' WS-OVD-STATUS
               PERFORM 9999-ABEND
           END-IF
           SET OVD-IS-OPEN TO TRUE
           OPEN OUTPUT AUDIT-FILE
           IF NOT AUD-OK
               DISPLAY 'MASTUPD: ERROR OPENING AUDIT REPORT, '
                       'STATUS = ' WS-AUD-STATUS
               PERFORM 9999-ABEND
           END-IF
           SET AUD-IS-OPEN TO TRUE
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
           IF ACCOUNT-TOUCHED
               PERFORM 7300-AUDIT-CLOSE-ACCOUNT
           END-IF
           PERFORM 8200-WRITE-NEWMAST
           .
      * Applies one transaction to the account in memory
       2200-APPLY-TRANS.
           ADD 1 TO WS-MATCHED
           IF ACCOUNT-UNTOUCHED
               PERFORM 7100-AUDIT-OPEN-ACCOUNT
           END-IF
           MOVE SPACES TO WS-OVD-REASON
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
                   PERFORM 2210-APPLY-DEBIT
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
           PERFORM 7200-AUDIT-TRANS
           .
      * Applies a withdrawal or fee, unless it breaks the overdraft rule
       2210-APPLY-DEBIT.
           COMPUTE WS-NEW-BALANCE = ACC-BALANCE - TR-AMOUNT
           MOVE SPACES TO WS-OVD-REASON
           EVALUATE TRUE
               WHEN ACC-SAVINGS AND WS-NEW-BALANCE < 0
                   MOVE 'SAVINGS CANNOT GO NEGATIVE' TO WS-OVD-REASON
               WHEN ACC-CURRENT AND WS-NEW-BALANCE < WS-OVERDRAFT-LIMIT
                   MOVE 'OVERDRAFT LIMIT EXCEEDED'   TO WS-OVD-REASON
           END-EVALUATE
           IF WS-OVD-REASON = SPACES
               COMPUTE ACC-BALANCE = WS-NEW-BALANCE
                   ON SIZE ERROR
                       PERFORM 2290-BALANCE-OVERFLOW
               END-COMPUTE
               ADD TR-AMOUNT TO WS-TOTAL-DEBITS
           ELSE
               PERFORM 8300-WRITE-OVERDRAFT
           END-IF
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
           MOVE TR-ACCOUNT  TO AU-ACCOUNT
           MOVE TR-ID       TO AU-TRANS-ID
           MOVE TR-TYPE     TO AU-TYPE
           MOVE TR-AMOUNT   TO AU-AMOUNT
           MOVE WS-AUD-UNMATCHED-LINE TO WS-AUDIT-PRINT
           PERFORM 8400-WRITE-AUDIT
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
           CLOSE OVD-FILE
           SET OVD-IS-CLOSED TO TRUE
           CLOSE AUDIT-FILE
           SET AUD-IS-CLOSED TO TRUE
           IF NOT MAST-OK OR NOT TRANS-OK OR NOT NEWMAST-OK
               OR NOT OVD-OK OR NOT AUD-OK
               DISPLAY 'MASTUPD: ERROR CLOSING FILES, STATUS = '
                       WS-MAST-STATUS ' / ' WS-TRANS-STATUS
                       ' / ' WS-NEWMAST-STATUS ' / ' WS-OVD-STATUS
                       ' / ' WS-AUD-STATUS
               PERFORM 9999-ABEND
           END-IF
           PERFORM 3200-CHECK-BALANCE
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
           MOVE WS-REFUSED-COUNT      TO WS-COUNT-ED
           DISPLAY 'MASTUPD: REFUSED DEBITS    : ' WS-COUNT-ED
           MOVE WS-TOTAL-REFUSED      TO WS-AMOUNT-ED
           DISPLAY 'MASTUPD: AMOUNT REFUSED    : ' WS-AMOUNT-ED
           MOVE WS-ACCOUNTS-UPDATED TO WS-COUNT-ED
           DISPLAY 'MASTUPD: ACCOUNTS UPDATED  : ' WS-COUNT-ED
           MOVE WS-OLD-TOTAL      TO WS-SIGNED-ED
           DISPLAY 'MASTUPD: OLD BALANCE TOTAL : ' WS-SIGNED-ED
           MOVE WS-EXPECTED-TOTAL TO WS-SIGNED-ED
           DISPLAY 'MASTUPD: EXPECTED TOTAL    : ' WS-SIGNED-ED
           MOVE WS-NEW-TOTAL      TO WS-SIGNED-ED
           DISPLAY 'MASTUPD: NEW BALANCE TOTAL : ' WS-SIGNED-ED
           IF TOTALS-IN-BALANCE
               DISPLAY 'MASTUPD: CONTROL TOTALS IN BALANCE'
           ELSE
               DISPLAY 'MASTUPD: *** CONTROL TOTALS OUT OF BALANCE ***'
           END-IF
           PERFORM 3300-SET-RETURN-CODE
           .
      * Checks that every cent, account and transaction is explained
       3200-CHECK-BALANCE.
           SET TOTALS-IN-BALANCE TO TRUE
           COMPUTE WS-EXPECTED-TOTAL = WS-OLD-TOTAL
                                     + WS-TOTAL-CREDITS
                                     - WS-TOTAL-DEBITS
                                     - WS-TOTAL-TF-OUT
                                     + WS-TOTAL-TF-IN
           IF WS-NEW-TOTAL NOT = WS-EXPECTED-TOTAL
               SET TOTALS-OUT-OF-BALANCE TO TRUE
           END-IF
           IF WS-TOTAL-TF-OUT NOT = WS-TOTAL-TF-IN
               SET TOTALS-OUT-OF-BALANCE TO TRUE
           END-IF
           IF WS-MAST-READ NOT = WS-MAST-WRITTEN
               SET TOTALS-OUT-OF-BALANCE TO TRUE
           END-IF
           IF WS-TRANS-READ NOT = WS-MATCHED + WS-UNMATCHED
               SET TOTALS-OUT-OF-BALANCE TO TRUE
           END-IF
           .
      * 8 beats 4 beats 0
       3300-SET-RETURN-CODE.
           EVALUATE TRUE
               WHEN TOTALS-OUT-OF-BALANCE
                   MOVE 8 TO RETURN-CODE
               WHEN WS-UNMATCHED > 0
                 OR WS-REFUSED-COUNT > 0
                   MOVE 4 TO RETURN-CODE
               WHEN OTHER
                   MOVE 0 TO RETURN-CODE
           END-EVALUATE
           .
      * First transaction for this account: print its opening balance
       7100-AUDIT-OPEN-ACCOUNT.
           SET ACCOUNT-TOUCHED TO TRUE
           ADD 1 TO WS-ACCOUNTS-UPDATED
           MOVE ACC-NUMBER    TO AA-ACCOUNT
           MOVE ACC-CUST-NAME TO AA-NAME
           MOVE ACC-TYPE      TO AA-TYPE
           MOVE ACC-BALANCE   TO AA-BALANCE
           MOVE WS-AUD-ACC-LINE TO WS-AUDIT-PRINT
           PERFORM 8400-WRITE-AUDIT
           .
      * One line per transaction, with the balance after it
       7200-AUDIT-TRANS.
           MOVE TR-ID       TO AT-TRANS-ID
           MOVE TR-TYPE     TO AT-TYPE
           MOVE TR-AMOUNT   TO AT-AMOUNT
           MOVE ACC-BALANCE TO AT-BALANCE
           EVALUATE TRUE
               WHEN TR-DEPOSIT
                   MOVE 'DEPOSIT'      TO AT-DESC
               WHEN TR-INTEREST
                   MOVE 'INTEREST'     TO AT-DESC
               WHEN TR-WITHDRAWAL
                   MOVE 'WITHDRAWAL'   TO AT-DESC
               WHEN TR-FEE
                   MOVE 'FEE'          TO AT-DESC
               WHEN TR-TRANSFER
                   MOVE 'TRANSFER OUT' TO AT-DESC
               WHEN TR-TRANSFER-CREDIT
                   MOVE 'TRANSFER IN'  TO AT-DESC
           END-EVALUATE
           EVALUATE TRUE
               WHEN WS-OVD-REASON NOT = SPACES
                   MOVE ' '            TO AT-SIGN
                   MOVE 'REFUSED: '    TO AT-STATUS
                   MOVE WS-OVD-REASON  TO AT-REASON
               WHEN TR-DEPOSIT OR TR-INTEREST OR TR-TRANSFER-CREDIT
                   MOVE '+'            TO AT-SIGN
                   MOVE SPACES         TO AT-STATUS AT-REASON
               WHEN OTHER
                   MOVE '-'            TO AT-SIGN
                   MOVE SPACES         TO AT-STATUS AT-REASON
           END-EVALUATE
           MOVE WS-AUD-TRANS-LINE TO WS-AUDIT-PRINT
           PERFORM 8400-WRITE-AUDIT
           .
      * Account finished: print its closing balance and a blank line
       7300-AUDIT-CLOSE-ACCOUNT.
           MOVE ACC-BALANCE TO AC-BALANCE
           MOVE WS-AUD-CLOSE-LINE TO WS-AUDIT-PRINT
           PERFORM 8400-WRITE-AUDIT
           MOVE SPACES TO WS-AUDIT-PRINT
           PERFORM 8400-WRITE-AUDIT
           .
      * Writes WS-AUDIT-PRINT to the audit report
       8400-WRITE-AUDIT.
           WRITE AUDIT-REC FROM WS-AUDIT-PRINT
           IF NOT AUD-OK
               DISPLAY 'MASTUPD: ERROR WRITING AUDIT REPORT, '
                       'STATUS = ' WS-AUD-STATUS
               PERFORM 9999-ABEND
           END-IF
           .
      * Reads the next master; at end of file the key is HIGH-VALUES
       8000-READ-MASTER.
           READ MAST-FILE
           EVALUATE TRUE
               WHEN MAST-OK
                   ADD 1 TO WS-MAST-READ
                   MOVE ACC-NUMBER TO WS-MAST-KEY
                   ADD ACC-BALANCE TO WS-OLD-TOTAL
                   SET ACCOUNT-UNTOUCHED TO TRUE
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
           ADD ACC-BALANCE TO WS-NEW-TOTAL
           .
      * Writes a refused debit to the overdraft report
       8300-WRITE-OVERDRAFT.
           MOVE TR-ID         TO OL-TRANS-ID
           MOVE TR-ACCOUNT    TO OL-ACCOUNT
           MOVE ACC-TYPE      TO OL-ACC-TYPE
           MOVE TR-TYPE       TO OL-TRANS-TYPE
           MOVE TR-AMOUNT     TO OL-AMOUNT
           MOVE ACC-BALANCE   TO OL-BALANCE
           MOVE WS-OVD-REASON TO OL-REASON
           WRITE OVD-REC FROM WS-OVD-LINE
           IF NOT OVD-OK
               DISPLAY 'MASTUPD: ERROR WRITING OVERDRAFT REPORT, '
                       'STATUS = ' WS-OVD-STATUS
               PERFORM 9999-ABEND
           END-IF
           ADD 1         TO WS-REFUSED-COUNT
           ADD TR-AMOUNT TO WS-TOTAL-REFUSED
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
           IF OVD-IS-OPEN
               CLOSE OVD-FILE
               SET OVD-IS-CLOSED TO TRUE
           END-IF
           IF AUD-IS-OPEN
               CLOSE AUDIT-FILE
               SET AUD-IS-CLOSED TO TRUE
           END-IF
           MOVE 12 TO RETURN-CODE
           DISPLAY 'MASTUPD: ABNORMAL END, RC = 12'
           STOP RUN
           .
