       IDENTIFICATION DIVISION.
       PROGRAM-ID. LOANCALC.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-TITLE       PIC X(30) VALUE 'LOAN CALCULATOR'.
       01  WS-SEPARATOR   PIC X(30) VALUE ALL '='.
       01  WS-INPUT       PIC X(15).
       01  WS-PRINCIPAL      PIC 9(7)V99.
       01  WS-PRINCIPAL-ED   PIC Z,ZZZ,ZZ9.99.
       01  WS-ANNUAL-RATE       PIC 99V999.
       01  WS-ANNUAL-RATE-ED       PIC Z9.999.
       01  WS-MONTHS       PIC 999.
       01  WS-MONTHS-ED       PIC Z99.
       01  WS-VALID-FLAG      PIC X   VALUE "N".
           88  INPUT-VALID            VALUE "Y".
           88  INPUT-INVALID          VALUE "N".
       01  WS-MONTHLY-RATE     PIC 9V9(9).
       01  WS-PAYMENT          PIC 9(7)V99.
       01  WS-TOTAL-REPAID     PIC 9(9)V99.
       01  WS-TOTAL-INTEREST   PIC 9(9)V99.
       01  WS-PAYMENT-ED       PIC Z,ZZZ,ZZ9.99.
       01  WS-TOTAL-REPAID-ED  PIC ZZZ,ZZZ,ZZ9.99.
       01  WS-TOTAL-INT-ED     PIC ZZZ,ZZZ,ZZ9.99.
       01  WS-MONTH            PIC 9(3).
       01  WS-MONTH-ED         PIC ZZ9.
       01  WS-INTEREST-PART    PIC 9(7)V99.
       01  WS-INTEREST-PART-ED   PIC Z,ZZZ,ZZ9.99.
       01  WS-PRINCIPAL-PART   PIC 9(7)V99.
       01  WS-PRINCIPAL-PART-ED   PIC Z,ZZZ,ZZ9.99.
       01  WS-BALANCE          PIC S9(7)V99.
       01  WS-BALANCE-ED       PIC Z,ZZZ,ZZ9.99-.
       01  WS-MONTH-PAYMENT    PIC 9(7)V99.
       01  WS-MONTH-PAYMENT-ED   PIC Z,ZZZ,ZZ9.99.
       PROCEDURE DIVISION.
      *MAIN PROCEDURE. 
       0000-MAIN.
           PERFORM 1000-PRINT-TITLE
           PERFORM 2000-GET-USER-INPUT
           PERFORM 3000-SHOW-USER-INPUT
           PERFORM 4000-CALCULATE
           PERFORM 5000-SHOW-SUMMARY
           PERFORM 6000-SHOW-SCHEDULE
           STOP RUN
           .
      *DISPLAYING APP TITLE. 
       1000-PRINT-TITLE.
           DISPLAY WS-SEPARATOR
           DISPLAY WS-TITLE
           DISPLAY WS-SEPARATOR
           .
      *GETTING USER INPUT. 
       2000-GET-USER-INPUT.
           SET INPUT-INVALID TO TRUE
           PERFORM 2100-GET-PRINCIPAL UNTIL INPUT-VALID
           SET INPUT-INVALID TO TRUE
           PERFORM 2200-GET-ANNUAL-RATE UNTIL INPUT-VALID
           SET INPUT-INVALID TO TRUE
           PERFORM 2300-GET-MONTHS UNTIL INPUT-VALID
           .

      *VALIDATE PRINCIPAL AMOUNT. 
       2100-GET-PRINCIPAL.
           DISPLAY "Enter the principal amount: " WITH NO ADVANCING
           ACCEPT WS-INPUT
           IF FUNCTION TEST-NUMVAL(WS-INPUT) NOT = 0
               DISPLAY "  Error: please enter a number"
           ELSE
               IF FUNCTION NUMVAL(WS-INPUT) <= 0
                  OR FUNCTION NUMVAL(WS-INPUT) > 9999999.99
                   DISPLAY "  Error: amount must be above 0 "
                           "and at most 9,999,999.99"
               ELSE
                   COMPUTE WS-PRINCIPAL = FUNCTION NUMVAL(WS-INPUT)
                   SET INPUT-VALID TO TRUE
               END-IF
           END-IF
           .

      *VALIDATE ANNUAL INTEREST RATE. 
       2200-GET-ANNUAL-RATE.
           DISPLAY "Enter the annual interest rate (as a percentage): " 
           WITH NO ADVANCING
           ACCEPT WS-INPUT
           IF FUNCTION TEST-NUMVAL(WS-INPUT) NOT = 0
               DISPLAY "  Error: please enter a number"
           ELSE
              IF FUNCTION NUMVAL(WS-INPUT) < 0
                  OR FUNCTION NUMVAL(WS-INPUT) > 99.999
                  DISPLAY "  Error: rate must be between 0 and 99.999"
              ELSE
                   COMPUTE WS-ANNUAL-RATE = FUNCTION NUMVAL(WS-INPUT)
                   SET INPUT-VALID TO TRUE
              END-IF
           END-IF
           .

      *VALIDATE NUMBER OF MONTHS. 
       2300-GET-MONTHS.
           DISPLAY "Enter the number of months for repayment: " 
           WITH NO ADVANCING
           ACCEPT WS-INPUT
           IF FUNCTION TEST-NUMVAL(WS-INPUT) NOT = 0
               DISPLAY "  Error: please enter a number"
           ELSE
               IF FUNCTION NUMVAL(WS-INPUT) <= 0
                  OR FUNCTION NUMVAL(WS-INPUT) > 360
                   DISPLAY "  Error: months must be above 0 "
                           "and at most 360"
               ELSE
                   COMPUTE WS-MONTHS = FUNCTION NUMVAL(WS-INPUT)
                   SET INPUT-VALID TO TRUE
               END-IF
           END-IF
           .

      *SHOWING USER INPUT. 
       3000-SHOW-USER-INPUT.
           MOVE WS-PRINCIPAL TO WS-PRINCIPAL-ED
           MOVE WS-ANNUAL-RATE TO WS-ANNUAL-RATE-ED
           MOVE WS-MONTHS TO WS-MONTHS-ED
           DISPLAY 'Principal Amount: ' WS-PRINCIPAL-ED
           DISPLAY 'Annual Interest Rate: ' WS-ANNUAL-RATE-ED
           DISPLAY 'Number of Months: ' WS-MONTHS-ED
           .

      *CALCULATE PAYMENT. 
       4000-CALCULATE.
           COMPUTE WS-MONTHLY-RATE ROUNDED = WS-ANNUAL-RATE / 100 / 12
           IF WS-MONTHLY-RATE = 0
               COMPUTE WS-PAYMENT ROUNDED = WS-PRINCIPAL / WS-MONTHS
           ELSE
               COMPUTE WS-PAYMENT ROUNDED = WS-PRINCIPAL * 
               (WS-MONTHLY-RATE / (1 - (1 + WS-MONTHLY-RATE) ** 
               (-WS-MONTHS)))
               ON SIZE ERROR
                DISPLAY "ERROR: payment too large"
               END-COMPUTE
           END-IF
           COMPUTE WS-TOTAL-REPAID ROUNDED = WS-PAYMENT * WS-MONTHS
           COMPUTE WS-TOTAL-INTEREST ROUNDED = WS-TOTAL-REPAID - 
           WS-PRINCIPAL
           .
      *SHOWING SUMMARY. 
       5000-SHOW-SUMMARY.
           MOVE WS-PAYMENT TO WS-PAYMENT-ED
           MOVE WS-TOTAL-REPAID TO WS-TOTAL-REPAID-ED
           MOVE WS-TOTAL-INTEREST TO WS-TOTAL-INT-ED
           DISPLAY "Monthly Payment: " WS-PAYMENT-ED
           DISPLAY "Total Repaid: " WS-TOTAL-REPAID-ED
           DISPLAY "Total Interest Paid: " WS-TOTAL-INT-ED
           .
      *SHOWING SCHEDULE
       6000-SHOW-SCHEDULE.
           MOVE WS-PRINCIPAL TO WS-BALANCE
           DISPLAY "PAYMENT SCHEDULE"
           DISPLAY "Month        Payment          Interest"
                   "       Principal     Balance"
           PERFORM 6100-SHOW-MONTH
               VARYING WS-MONTH FROM 1 BY 1
               UNTIL WS-MONTH > WS-MONTHS
           .
      *SHOWING MONTHLY PAYMENT DETAILS
       6100-SHOW-MONTH.
           COMPUTE WS-INTEREST-PART ROUNDED = WS-BALANCE * 
           WS-MONTHLY-RATE
           IF WS-MONTH=WS-MONTHS
               COMPUTE WS-MONTH-PAYMENT ROUNDED =
                       WS-BALANCE + WS-INTEREST-PART
           ELSE
               MOVE WS-PAYMENT TO WS-MONTH-PAYMENT
           END-IF
           COMPUTE WS-PRINCIPAL-PART ROUNDED = WS-MONTH-PAYMENT - 
           WS-INTEREST-PART
           COMPUTE WS-BALANCE ROUNDED = WS-BALANCE - WS-PRINCIPAL-PART
           MOVE WS-BALANCE TO WS-BALANCE-ED
           MOVE WS-MONTH TO WS-MONTH-ED
           MOVE WS-INTEREST-PART TO WS-INTEREST-PART-ED
           MOVE WS-PRINCIPAL-PART TO WS-PRINCIPAL-PART-ED
           MOVE WS-MONTH-PAYMENT TO WS-MONTH-PAYMENT-ED
           DISPLAY WS-MONTH "    " WS-MONTH-PAYMENT-ED "    " 
                   WS-INTEREST-PART-ED "    " 
                   WS-PRINCIPAL-PART-ED "    " 
                   WS-BALANCE-ED
           .