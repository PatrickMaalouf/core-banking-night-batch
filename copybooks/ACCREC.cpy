      *****************************************************************
      * ACCREC   - CUSTOMER ACCOUNT MASTER RECORD
      * LENGTH   - 64 CHARACTERS
      * USED BY  - ACCLIST (PROGRAM 2), MASTUPD (PROGRAM 4)
      * CHANGES  - RECOMPILE EVERY PROGRAM LISTED ABOVE
      *****************************************************************
       01  ACC-REC.
           05  ACC-NUMBER      PIC 9(10).
           05  ACC-CUST-NAME   PIC X(30).
           05  ACC-BRANCH-CODE PIC X(4).
           05  ACC-TYPE        PIC X(1).
               88  ACC-CURRENT         VALUE 'C'.
               88  ACC-SAVINGS         VALUE 'S'.
           05  ACC-BALANCE     PIC S9(8)V99 SIGN IS TRAILING SEPARATE.
           05  ACC-OPEN-DATE   PIC 9(8).
           