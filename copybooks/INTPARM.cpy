      *****************************************************************
      * INTPARM  - PARAMETER BLOCK FOR SUBPROGRAM INTCALC
      * IN       - IP-BALANCE, IP-ANNUAL-RATE, IP-DAYS
      * OUT      - IP-INTEREST, IP-STATUS
      * USED BY  - INTCALC (CALLED), MTHEND AND DRVINT (CALLERS)
      *****************************************************************
       01  INT-PARMS.
           05  IP-BALANCE      PIC S9(8)V99.
           05  IP-ANNUAL-RATE  PIC 99V999.
           05  IP-DAYS         PIC 99.
           05  IP-INTEREST     PIC S9(8)V99.
           05  IP-STATUS       PIC XX.
               88  IP-OK               VALUE '00'.
               88  IP-BAD-INPUT        VALUE '04'.
               88  IP-OVERFLOW         VALUE '08'.
               