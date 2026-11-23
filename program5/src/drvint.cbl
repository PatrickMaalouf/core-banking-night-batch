       IDENTIFICATION DIVISION.
       PROGRAM-ID. DRVINT.
      *  TEST DRIVER FOR INTCALC: KNOWN INPUTS, KNOWN ANSWERS
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           COPY INTPARM.
       01  WS-EXPECTED         PIC S9(8)V99.
       01  WS-EXP-STATUS       PIC XX.
       01  WS-BAL-ED           PIC ZZ,ZZZ,ZZ9.99-.
       01  WS-INT-ED           PIC ZZ,ZZZ,ZZ9.99-.
       01  WS-FAILURES         PIC 99      VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 500.00    TO IP-BALANCE
           MOVE 2.000     TO IP-ANNUAL-RATE
           MOVE 30        TO IP-DAYS
           MOVE 0.82      TO WS-EXPECTED
           MOVE '00'      TO WS-EXP-STATUS
           PERFORM 1000-RUN-TEST
           MOVE 10000.00  TO IP-BALANCE
           MOVE 2.500     TO IP-ANNUAL-RATE
           MOVE 30        TO IP-DAYS
           MOVE 20.55     TO WS-EXPECTED
           PERFORM 1000-RUN-TEST
           MOVE -1103.24  TO IP-BALANCE
           MOVE 12.000    TO IP-ANNUAL-RATE
           MOVE 30        TO IP-DAYS
           MOVE -10.88    TO WS-EXPECTED
           PERFORM 1000-RUN-TEST
           MOVE 25046.10  TO IP-BALANCE
           MOVE 2.500     TO IP-ANNUAL-RATE
           MOVE 31        TO IP-DAYS
           MOVE 53.18     TO WS-EXPECTED
           PERFORM 1000-RUN-TEST
           MOVE 0         TO IP-BALANCE
           MOVE 2.500     TO IP-ANNUAL-RATE
           MOVE 30        TO IP-DAYS
           MOVE 0         TO WS-EXPECTED
           PERFORM 1000-RUN-TEST
           MOVE 500.00    TO IP-BALANCE
           MOVE 2.000     TO IP-ANNUAL-RATE
           MOVE 0         TO IP-DAYS
           MOVE 0         TO WS-EXPECTED
           MOVE '04'      TO WS-EXP-STATUS
           PERFORM 1000-RUN-TEST
           IF WS-FAILURES = 0
               DISPLAY 'DRVINT: ALL TESTS PASSED'
           ELSE
               DISPLAY 'DRVINT: ' WS-FAILURES ' TEST(S) FAILED'
               MOVE 8 TO RETURN-CODE
           END-IF
           STOP RUN
           .
       1000-RUN-TEST.
           CALL 'INTCALC' USING INT-PARMS
           MOVE IP-BALANCE  TO WS-BAL-ED
           MOVE IP-INTEREST TO WS-INT-ED
           IF IP-INTEREST = WS-EXPECTED AND IP-STATUS = WS-EXP-STATUS
               DISPLAY 'PASS  ' WS-BAL-ED '  ' IP-DAYS ' DAYS  -> '
                       WS-INT-ED '  STATUS ' IP-STATUS
           ELSE
               DISPLAY 'FAIL  ' WS-BAL-ED '  ' IP-DAYS ' DAYS  -> '
                       WS-INT-ED '  STATUS ' IP-STATUS
               MOVE WS-EXPECTED TO WS-INT-ED
               DISPLAY '      EXPECTED ' WS-INT-ED
                       '  STATUS ' WS-EXP-STATUS
               ADD 1 TO WS-FAILURES
           END-IF
           .
           