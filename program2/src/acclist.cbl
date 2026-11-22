       IDENTIFICATION DIVISION.
       PROGRAM-ID. ACCLIST.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT ACC-FILE ASSIGN TO 'data/ACCOUNTS.DAT'
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-ACC-STATUS.
           SELECT RPT-FILE ASSIGN TO 'out/ACCLIST.RPT'
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-RPT-STATUS.
       DATA DIVISION.
       FILE SECTION.
       FD ACC-FILE.
       01 ACC-REC.
           05 ACC-NUMBER    PIC 9(10).
           05 ACC-CUST-NAME PIC X(30).
           05 ACC-BRANCH-CODE PIC X(4).
           05 ACC-TYPE PIC X(1).
           05 ACC-BALANCE PIC S9(8)V99 SIGN IS TRAILING SEPARATE.
           05 ACC-OPEN-DATE PIC 9(8).
       FD RPT-FILE.
       01 RPT-LINE PIC X(132).
       WORKING-STORAGE SECTION.
       01 WS-EOF-FLAG PIC X VALUE 'N'.
           88 END-OF-FILE VALUE 'Y'.
           88 NOT-END-OF-FILE VALUE 'N'.
       01 WS-REC-COUNT PIC 9(5) VALUE 0.
       01 WS-REC-COUNT-ED PIC ZZZ,ZZ9.
       01 WS-ACC-STATUS PIC XX.
           88 ACC-FILE-OK VALUE '00'.
           88 ACC-FILE-EOF VALUE '10'.
       01 WS-RPT-STATUS PIC XX.
           88 RPT-FILE-OK VALUE '00'.
       01 WS-DETAIL-LINE.
           05 FILLER PIC X(1) VALUE SPACES.
           05 DL-ACC-NUMBER PIC 9(10).
           05 FILLER PIC X(2) VALUE SPACES.
           05 DL-CUST-NAME PIC X(30).
           05 FILLER PIC X(2) VALUE SPACES.
           05 DL-BRANCH PIC X(4).
           05 FILLER PIC X(2) VALUE SPACES.
           05 DL-TYPE PIC X(1).
           05 FILLER PIC X(2) VALUE SPACES.
           05 DL-BALANCE PIC ZZ,ZZZ,ZZ9.99-.
           05 FILLER PIC X(1) VALUE SPACES.
           05 DL-FLAG PIC X(2).
           05 FILLER PIC X(2) VALUE SPACES.
           05 DL-OPEN-DATE PIC 9999/99/99.
       01  WS-RUN-DATE         PIC 9(8).
       01  WS-PAGE-COUNT       PIC 9(3)    VALUE 0.
       01  WS-LINE-COUNT       PIC 99      VALUE 99.
       01  WS-LINES-PER-PAGE   PIC 99      VALUE 20.
       01  WS-PRINT-LINE       PIC X(132).
       01  WS-ADVANCE          PIC 9       VALUE 1.
       01  WS-TOTAL-BALANCE    PIC S9(13)V99  VALUE 0.
       01  WS-NEG-COUNT        PIC 9(5)       VALUE 0.
       01  WS-HEADER-1.
           05  FILLER          PIC X(20)   VALUE 'BANQUE PATSERVER'.
           05  FILLER          PIC X(22)   VALUE 'ACCOUNT LISTING'.
           05  FILLER          PIC X(10)   VALUE 'RUN DATE: '.
           05  H1-RUN-DATE     PIC 9999/99/99.
           05  FILLER          PIC X(4)    VALUE SPACES.
           05  FILLER          PIC X(6)    VALUE 'PAGE: '.
           05  H1-PAGE         PIC ZZ9.
       01 WS-HEADER-2.
           05 FILLER PIC X(1) VALUE SPACES.
           05 FILLER PIC X(10) VALUE 'ACCOUNT'.
           05 FILLER PIC X(2) VALUE SPACES.
           05 FILLER PIC X(30) VALUE 'CUSTOMER NAME'.
           05 FILLER PIC X(2) VALUE SPACES.
           05 FILLER PIC X(4) VALUE 'BRCH'.
           05 FILLER PIC X(2) VALUE SPACES.
           05 FILLER PIC X(1) VALUE 'T'.
           05 FILLER PIC X(2) VALUE SPACES.
           05 FILLER PIC X(14) VALUE '      BALANCE ' .
           05 FILLER PIC X(1) VALUE SPACES.
           05 FILLER PIC X(2) VALUE SPACES.
           05 FILLER PIC X(2) VALUE SPACES.
           05 FILLER PIC X(10) VALUE 'OPENED'.
       01  WS-HEADER-3         PIC X(132)   VALUE ALL '-'.
       01  WS-FOOTER-COUNT.
           05  FILLER PIC X(21)   VALUE ' ACCOUNTS LISTED   : '.
           05  FILLER PIC X(14)   VALUE SPACES.
           05  FT-COUNT PIC ZZ,ZZ9.
       01  WS-FOOTER-TOTAL.
           05  FILLER PIC X(21)   VALUE ' TOTAL BALANCE     : '.
           05  FT-TOTAL PIC Z,ZZZ,ZZZ,ZZZ,ZZ9.99-.
       01  WS-FOOTER-NEG.
           05  FILLER PIC X(21)   VALUE ' NEGATIVE BALANCES : '.
           05  FILLER PIC X(14)   VALUE SPACES.
           05  FT-NEG PIC ZZ,ZZ9.
       01  WS-FOOTER-END.
           05  FILLER PIC X(30)   VALUE SPACES.
           05  FILLER PIC X(21)   VALUE '*** END OF REPORT ***'.
       01  WS-FOOTER-LEGEND.
           05  FILLER PIC X(1)    VALUE SPACES.
           05  FILLER PIC X(21)   VALUE '** = NEGATIVE BALANCE'.
       PROCEDURE DIVISION.
       0000-MAIN.
           PERFORM 1000-INITIALIZE
           PERFORM 2000-PROCESS UNTIL END-OF-FILE
           PERFORM 3000-TERMINATE
           STOP RUN
           .
      *Opens the account file and reads the first record
       1000-INITIALIZE.
           MOVE 0 TO WS-REC-COUNT
           SET NOT-END-OF-FILE TO TRUE
           OPEN INPUT ACC-FILE
           IF NOT ACC-FILE-OK
               DISPLAY 'ERROR OPENING ACCOUNT FILE, STATUS: ' 
               WS-ACC-STATUS
               MOVE 12 TO RETURN-CODE
               STOP RUN
           END-IF
           OPEN OUTPUT RPT-FILE
           IF NOT RPT-FILE-OK
               DISPLAY 'ERROR OPENING REPORT FILE, STATUS: ' 
               WS-RPT-STATUS
               MOVE 12 TO RETURN-CODE
               STOP RUN
           END-IF
           MOVE FUNCTION CURRENT-DATE(1:8) TO WS-RUN-DATE
           PERFORM 8000-READ-ACCOUNT
           .
      *PROCESS
       2000-PROCESS.
           IF WS-LINE-COUNT >= WS-LINES-PER-PAGE
               PERFORM 4000-PRINT-HEADINGS
           END-IF
           ADD 1 TO WS-REC-COUNT
           ADD ACC-BALANCE TO WS-TOTAL-BALANCE
           IF ACC-BALANCE IS NEGATIVE
               ADD 1 TO WS-NEG-COUNT
           END-IF
           MOVE ACC-NUMBER TO DL-ACC-NUMBER
           MOVE ACC-CUST-NAME TO DL-CUST-NAME
           MOVE ACC-BRANCH-CODE TO DL-BRANCH
           MOVE ACC-TYPE TO DL-TYPE
           MOVE ACC-BALANCE TO DL-BALANCE
           MOVE ACC-OPEN-DATE TO DL-OPEN-DATE
           IF ACC-BALANCE IS NEGATIVE
               MOVE '**' TO DL-FLAG
           ELSE
               MOVE SPACES TO DL-FLAG
           END-IF
           MOVE WS-DETAIL-LINE TO WS-PRINT-LINE
           MOVE 1 TO WS-ADVANCE
           PERFORM 8100-WRITE-LINE
           ADD 1 TO WS-LINE-COUNT
           PERFORM 8000-READ-ACCOUNT
           .
      *Closes the file and shows the totals
       3000-TERMINATE.
           PERFORM 5000-PRINTS-TOTALS
           CLOSE ACC-FILE
           CLOSE RPT-FILE
           IF NOT ACC-FILE-OK
               DISPLAY 'ACCLIST: ERROR CLOSING ACCOUNT FILE,'
                       'STATUS =' WS-ACC-STATUS
               MOVE 12 TO RETURN-CODE
           END-IF
           IF NOT RPT-FILE-OK
               DISPLAY 'ACCLIST: ERROR CLOSING REPORT FILE, '
                       'STATUS = ' WS-RPT-STATUS
               MOVE 12 TO RETURN-CODE
           END-IF
           MOVE WS-REC-COUNT TO WS-REC-COUNT-ED
           DISPLAY 'TOTAL RECORDS READ: ' WS-REC-COUNT-ED
           .
      * Starts a new page and prints the three heading lines
       4000-PRINT-HEADINGS.
           ADD 1 TO WS-PAGE-COUNT
           MOVE WS-PAGE-COUNT TO H1-PAGE
           MOVE WS-RUN-DATE   TO H1-RUN-DATE
           MOVE WS-HEADER-1   TO WS-PRINT-LINE
           PERFORM 8110-WRITE-NEW-PAGE
           MOVE WS-HEADER-2   TO WS-PRINT-LINE
           MOVE 2             TO WS-ADVANCE
           PERFORM 8100-WRITE-LINE
           MOVE WS-HEADER-3   TO WS-PRINT-LINE
           MOVE 1             TO WS-ADVANCE
           PERFORM 8100-WRITE-LINE
           MOVE 0             TO WS-LINE-COUNT
           .
      *Prints the control totals at the end of the report
       5000-PRINTS-TOTALS.
           IF WS-PAGE-COUNT = 0
              OR WS-LINE-COUNT + 8 > WS-LINES-PER-PAGE
               PERFORM 4000-PRINT-HEADINGS
           END-IF
           MOVE WS-REC-COUNT     TO FT-COUNT
           MOVE WS-TOTAL-BALANCE TO FT-TOTAL
           MOVE WS-NEG-COUNT     TO FT-NEG
           MOVE WS-HEADER-3      TO WS-PRINT-LINE
           MOVE 2                TO WS-ADVANCE
           PERFORM 8100-WRITE-LINE
           MOVE WS-FOOTER-COUNT  TO WS-PRINT-LINE
           MOVE 1                TO WS-ADVANCE
           PERFORM 8100-WRITE-LINE
           MOVE WS-FOOTER-TOTAL  TO WS-PRINT-LINE
           PERFORM 8100-WRITE-LINE
           MOVE WS-FOOTER-NEG    TO WS-PRINT-LINE
           PERFORM 8100-WRITE-LINE
           MOVE WS-FOOTER-END    TO WS-PRINT-LINE
           PERFORM 8100-WRITE-LINE
           MOVE 2                TO WS-ADVANCE
           MOVE WS-FOOTER-LEGEND  TO WS-PRINT-LINE
           PERFORM 8100-WRITE-LINE
           .
      *Reads the next account and checks the file status
       8000-READ-ACCOUNT.
           READ ACC-FILE
           EVALUATE TRUE
               WHEN ACC-FILE-OK
                   CONTINUE
               WHEN ACC-FILE-EOF
                   SET END-OF-FILE TO TRUE
               WHEN OTHER
                   DISPLAY 'ACCLIST: ERROR READING ACCOUNT FILE,' 
                           'STATUS =' WS-ACC-STATUS
                   MOVE 12 TO RETURN-CODE
                   STOP RUN
           END-EVALUATE
           .
      *Writes WS-PRINT-LINE after WS-ADVANCE lines
       8100-WRITE-LINE.
           WRITE RPT-LINE FROM WS-PRINT-LINE
               AFTER ADVANCING WS-ADVANCE LINES
           PERFORM 8190-CHECK-WRITE
           .
      *Writes WS-PRINT-LINE at the top of a new page
       8110-WRITE-NEW-PAGE.
           WRITE RPT-LINE FROM WS-PRINT-LINE
               AFTER ADVANCING PAGE
           PERFORM 8190-CHECK-WRITE
           .
      * Checks the status of the last WRITE
       8190-CHECK-WRITE.
           IF NOT RPT-FILE-OK
               DISPLAY 'ACCLIST: ERROR WRITING REPORT FILE, '
                       'STATUS = ' WS-RPT-STATUS
               MOVE 12 TO RETURN-CODE
               STOP RUN
           END-IF
           .
