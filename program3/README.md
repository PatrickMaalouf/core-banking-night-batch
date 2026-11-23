# Program 3: Daily Transaction Validation (COBOL)

A batch COBOL program that validates the day's transaction file before anything is posted to customer accounts. Every transaction is checked against eight rules and written either to a valid file, which goes on to the master file update (Program 4), or to a reject file with a reason code. The program ends with a control report and a return code a batch scheduler can act on. It's the third of five banking-themed COBOL practice programs.

## What it does

1. Opens the transaction file and the two output files, checking every file operation.
2. Reads each transaction and applies eight validation rules in order. The first rule that fails decides the reject reason.
3. Writes valid transactions unchanged to `VALID.DAT`.
4. Writes rejected transactions to `REJECTS.DAT`, with the original record, a reason code and a description.
5. Accumulates control totals: record counts, amounts and rejects per rule.
6. Checks that every record and every amount is accounted for (read = valid + rejected).
7. Prints a control report and sets the return code: 0, 4, 8 or 12.

## Requirements

- [GnuCOBOL](https://gnucobol.sourceforge.io/) 3.x
- Linux (tested on Ubuntu)

## Build and run

Run from the `program3` folder, because the file paths are relative to it:

```bash
cd program3
mkdir -p out
cobc -x -Wall -o trnvalid -I ../copybooks src/trnvalid.cbl
./trnvalid; echo "RC=$?"
```

To save the control report to a file:

```bash
./trnvalid > out/CONTROL.RPT
```

While testing, compile with `-debug` so that a table subscript out of range stops the program with a clear message.

## Files

| File | Direction | Description |
|---|---|---|
| `data/TRANS.DAT` | input | The day's transactions, one 52-character record per line |
| `out/VALID.DAT` | output | Transactions that passed every rule, unchanged (52 characters) |
| `out/REJECTS.DAT` | output | Rejected transactions: original record + reason code + description (87 characters) |
| standard output | output | The control report (SYSOUT on the mainframe) |

### Transaction record layout (`TRANS.DAT`)

| Field | Columns | Length | Picture | Notes |
|---|---|---|---|---|
| Transaction ID | 1–8 | 8 | `9(8)` | |
| Account number | 9–18 | 10 | `9(10)` | |
| Type | 19–20 | 2 | `X(2)` | DP deposit, WD withdrawal, TF transfer, FE fee, IN interest |
| Amount | 21–31 | 11 | `9(9)V99` | always positive |
| Date | 32–39 | 8 | `9(8)` | YYYYMMDD, also redefined as year / month / day |
| Channel | 40–42 | 3 | `X(3)` | ATM, BRN (branch), WEB, MOB (mobile) |
| Target account | 43–52 | 10 | `9(10)` | transfers only, otherwise zeros |

### Reject record layout (`REJECTS.DAT`)

| Field | Columns | Length |
|---|---|---|
| Original transaction | 1–52 | 52 |
| Reason code | 54–56 | 3 |
| Description | 58–87 | 30 |

## Validation rules

Rules are applied in this order. **The first rule that fails is the reject reason**, and later rules are not checked. The order also protects later rules: for example, R05 compares the date with today, which only makes sense once R04 has confirmed it is a real date.

| Code | Rule | Rejected when |
|---|---|---|
| R01 | Account number | not numeric, or zero |
| R02 | Transaction type | not DP, WD, TF, FE or IN |
| R03 | Amount | not numeric, or zero |
| R04 | Date | not numeric, month not 1–12, or day not valid for the month (leap years handled) |
| R05 | Future date | later than the run date |
| R06 | Transfer | transfer with a target that is not numeric, is zero, or equals the source account |
| R07 | ATM limit | withdrawal at an ATM over 1,000.00 (exactly 1,000.00 is allowed) |
| R08 | Channel | not ATM, BRN, WEB or MOB |

Whether the account actually exists is not checked here. That is Program 4's job, when transactions are matched against the master file.

## Return codes

| RC | Meaning |
|---|---|
| 0 | All transactions valid, control totals in balance |
| 4 | Some transactions rejected, control totals in balance |
| 8 | Control totals out of balance: records or amounts not accounted for |
| 12 | Abend: a file could not be opened, read, written or closed |

RC 8 takes priority over RC 4. On RC 12, the program closes any open files before stopping.

## Control report

```
TRNVALID CONTROL REPORT          RUN DATE: 2026/11/22
-----------------------------------------------------
RECORDS READ        :        32
RECORDS VALID       :        18
RECORDS REJECTED    :        14

AMOUNT READ         :         18,497.94
AMOUNT VALID        :         14,627.93
AMOUNT REJECTED     :          3,870.01
AMOUNTS NOT NUMERIC :         1

REJECTS BY REASON
R01 INVALID ACCOUNT           :         2
R02 UNKNOWN TYPE              :         2
R03 INVALID AMOUNT            :         2
R04 INVALID DATE              :         3
R05 FUTURE DATE               :         1
R06 INVALID TRANSFER          :         2
R07 ATM LIMIT EXCEEDED        :         1
R08 UNKNOWN CHANNEL           :         1

CONTROL TOTALS IN BALANCE
```

Amounts that are not numeric cannot be added up safely, so they are counted separately instead of being included in the totals.

## Tests

The test file has 32 transactions, built so that every rule is triggered at least once, together with the edge cases that must pass.

| Test | Expected result |
|---|---|
| Normal data | 18 valid, 14 rejected (all 14 with the expected reason), in balance, RC 4 |
| ATM withdrawal of exactly 1,000.00 | valid |
| ATM withdrawal of 1,000.01 | R07 |
| Branch withdrawal of 1,500.00 | valid (the limit applies to ATMs only) |
| 29 February 2024 / 29 February 2025 | valid / R04 |
| 31 April, month 13 | R04 |
| Record failing both R02 and R08 | R02 (first rule wins) |
| Account not in the master file | valid (checked in Program 4) |
| `VALID.DAT` fed back in as input | 18 valid, 0 rejected, RC 0 |
| A line removed from the amount totals | out of balance, RC 8 |
| Missing input file or `out` folder | error message with the file status, files closed, RC 12 |

## Program structure

| Paragraph | Purpose |
|---|---|
| `0000-MAIN` | Controls the flow: initialise, process each record, terminate |
| `1000-INITIALIZE` | Opens the three files, gets the run date, clears the counters, priming read |
| `2000-PROCESS` | Validates one transaction, writes it to the valid or reject file, adds up the amounts |
| `2100-VALIDATE` | Applies the eight rules in order; the first failure wins |
| `2110-CHECK-ACCOUNT` | R01 |
| `2120-CHECK-TYPE` | R02 |
| `2130-CHECK-AMOUNT` | R03 |
| `2140-CHECK-DATE` | R04 |
| `2141-SET-DAYS-IN-MONTH` | Days in the month, using the leap year result for February |
| `2145-SET-LEAP-YEAR` | Leap year rule (÷400, ÷100, ÷4) |
| `2150-CHECK-FUTURE-DATE` | R05 |
| `2160-CHECK-TRANSFER` | R06 |
| `2170-CHECK-ATM-LIMIT` | R07 |
| `2180-CHECK-CHANNEL` | R08 |
| `2200-ADD-AMOUNTS` | Adds numeric amounts to the control totals |
| `3000-TERMINATE` | Closes the files, then checks the balance, prints the report and sets the RC |
| `3100-PRINT-CONTROL-REPORT` | Displays the control report |
| `3200-CHECK-BALANCE` | Checks read = valid + rejected, for counts and amounts |
| `3300-SET-RETURN-CODE` | Sets RC 8, 4 or 0 |
| `8000-READ-TRANS` | Reads the next transaction and checks the file status |
| `8100-WRITE-VALID` | Writes a valid transaction |
| `8200-WRITE-REJECT` | Writes a reject and counts it by reason |
| `9999-ABEND` | Closes any open files, sets RC 12 and stops |

## What I learned

- 88-levels with several values (`VALUE 'DP' 'WD' ...`) and ranges (`VALUE 1 THRU 12`), placed under fields in the FD record
- The class test `IS NUMERIC`, and why it must come before any comparison or arithmetic (S0C7 data exceptions)
- `EVALUATE TRUE` and `EVALUATE field`, stacked `WHEN`s, and putting the most specific condition first
- `REDEFINES` to see the same bytes two ways: a date as one field or as year, month and day, and a table of constants
- The leap year rule and `FUNCTION MOD`
- Why YYYYMMDD dates compare correctly as numbers
- Validating in a fixed order, with "first rule wins", and why the order protects later rules
- Named limits instead of magic numbers, and testing boundaries (`>` versus `>=`)
- `OCCURS` tables, subscripts, `INITIALIZE`, inline `PERFORM VARYING ... END-PERFORM`, and `-debug` for subscript checking
- A shared abend paragraph with open-file flags, so every error path closes its files
- Control totals, a balancing check that tests the program itself, and return codes 0 / 4 / 8 / 12
- Testing a program on its own output to check that its rules are consistent
- Checking that the compiled program matches the source (`cobc ... && ./program`)
- Why a pipe in a shell command can hide a program's return code

## Possible improvements

- Read the business date from a parameter file instead of the system clock, so runs are repeatable
- Move the transaction record layout into a copybook so Program 4 can share it
- Valid totals by transaction type
- Read the ATM limit from a parameter file
- Check a trailer record from the sending system (expected record count and amount)