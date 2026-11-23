      *****************************************************************
      * TRANREC  - DAILY TRANSACTION RECORD
      * LENGTH   - 52 CHARACTERS
      * USED BY  - TRNVALID (PROGRAM 3), MASTUPD (PROGRAM 4)
      * CHANGES  - RECOMPILE EVERY PROGRAM LISTED ABOVE
      *****************************************************************
       01  TRANS-REC.
           05  TR-ID           PIC 9(8).
           05  TR-ACCOUNT      PIC 9(10).
           05  TR-TYPE         PIC X(2).
               88  TR-TYPE-VALID       VALUE 'DP' 'WD' 'TF' 'FE' 'IN'.
               88  TR-DEPOSIT          VALUE 'DP'.
               88  TR-WITHDRAWAL       VALUE 'WD'.
               88  TR-TRANSFER         VALUE 'TF'.
               88  TR-TRANSFER-CREDIT  VALUE 'TC'.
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
           