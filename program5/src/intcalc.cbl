       IDENTIFICATION DIVISION.
       PROGRAM-ID. INTCALC.
      *****************************************************************
      * INTCALC - CALCULATES INTEREST FOR ONE ACCOUNT FOR N DAYS
      *           INTEREST = BALANCE X RATE / 100 X DAYS / 365
      *           A NEGATIVE BALANCE GIVES NEGATIVE INTEREST (A CHARGE)
      *           NO FILES, NO DISPLAYS: RESULTS GO BACK IN INT-PARMS
      *****************************************************************
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-DAYS-IN-YEAR     PIC 999     VALUE 365.
       LINKAGE SECTION.
           COPY INTPARM.
       PROCEDURE DIVISION USING INT-PARMS.
       0000-MAIN.
           MOVE 0    TO IP-INTEREST
           SET IP-OK TO TRUE
           IF IP-DAYS < 1 OR IP-DAYS > 31
               SET IP-BAD-INPUT TO TRUE
           ELSE
               COMPUTE IP-INTEREST ROUNDED =
                       IP-BALANCE * IP-ANNUAL-RATE / 100
                                  * IP-DAYS / WS-DAYS-IN-YEAR
                   ON SIZE ERROR
                       MOVE 0 TO IP-INTEREST
                       SET IP-OVERFLOW TO TRUE
               END-COMPUTE
           END-IF
           GOBACK
           .
           