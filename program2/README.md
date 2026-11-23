# Program 2: Customer Account Listing Report (COBOL)

A batch COBOL program that reads the bank's customer account file and produces a paginated report for branch managers, with page headers, flags on overdrawn accounts and control totals at the end. It's the second of five banking-themed COBOL practice programs, and the first one that works with files.

## What it does

1. Opens the account file and the report file, checking the status of every file operation.
2. Reads each account record using the priming-read pattern.
3. Writes one formatted detail line per account to the report.
4. Starts a new page every 20 accounts, with a header showing the bank name, report title, run date and page number.
5. Flags every negative balance with `**`.
6. Ends the report with control totals: number of accounts, total balance and number of negative balances.
7. Ends with a return code a batch scheduler can act on.

## Requirements

- [GnuCOBOL](https://gnucobol.sourceforge.io/) 3.x
- Linux (tested on Ubuntu)

## Build and run

Run from the `program2` folder, because the file paths are relative to it:

```bash
cd program2
mkdir -p out
cobc -x -Wall -I ../copybooks -o acclist src/acclist.cbl
./acclist; echo "RC=$?"
less out/ACCLIST.RPT
```

## Files

| File | Direction | Description |
|---|---|---|
| `data/ACCOUNTS.DAT` | input | Customer account master, one 64-character record per line |
| `out/ACCLIST.RPT` | output | The printed report, 132 characters wide, with form feeds between pages |

### Input record layout (`ACCOUNTS.DAT`)

| Field | Columns | Length | COBOL picture | Example |
|---|---|---|---|---|
| Account number | 1–10 | 10 | `9(10)` | `1000000001` |
| Customer name | 11–40 | 30 | `X(30)` | `JEAN DUPONT` |
| Branch code | 41–44 | 4 | `X(4)` | `PAR1` |
| Account type | 45 | 1 | `X(1)` | `C` current, `S` savings |
| Balance | 46–56 | 11 | `S9(8)V99 SIGN IS TRAILING SEPARATE` | `0000045075-` = −450.75 |
| Open date | 57–64 | 8 | `9(8)` (YYYYMMDD) | `20190315` |

## Return codes

| RC | Meaning |
|---|---|
| 0 | Report produced successfully |
| 12 | A file could not be opened, read, written or closed. The message on screen names the file and its status code |

Common file status codes: `00` success, `10` end of file, `35` file not found (or the `out` folder is missing), `30` I/O error.

## Sample output

```
BANQUE PATSERVER    ACCOUNT LISTING       RUN DATE: 2026/11/22    PAGE:   1

 ACCOUNT     CUSTOMER NAME                   BRCH  T        BALANCE      OPENED
-----------------------------------------------------------------------------------
 1000000001  JEAN DUPONT                     PAR1  C       1,500.00      2019/03/15
 1000000002  MARIE LEFEBVRE                  PAR1  S      25,000.50      2020/07/01
 1000000003  KARIM HADDAD                    LYO2  C         450.75- **  2021/01/10
 ...

BANQUE PATSERVER    ACCOUNT LISTING       RUN DATE: 2026/11/22    PAGE:   2
 ...
 1000000032  GABRIEL CLEMENT                 PAR2  S      18,452.90      2017/10/02

-----------------------------------------------------------------------------------
 ACCOUNTS LISTED   :                   32
 TOTAL BALANCE     :         1,124,377.88
 NEGATIVE BALANCES :                    7
 ** = NEGATIVE BALANCE

                              *** END OF REPORT ***
```

## Reconciliation

The report's total balance is checked against an independent calculation from the raw input file:

```bash
awk '{ v = substr($0,46,10) / 100; if (substr($0,56,1) == "-") v = -v; t += v }
     END { printf "%.2f\n", t }' data/ACCOUNTS.DAT
```

Both must match to the cent.

## Tests

| Test | Expected result |
|---|---|
| 32 records | 2 pages (20 + 12 accounts), 7 flagged, totals match the `awk` check, RC 0 |
| Exactly 20 records | 1 page only, with no empty page at the end |
| 21 records | Page 2 holds exactly 1 account |
| Empty input file | Headers on page 1, all totals 0, RC 0 |
| Missing input file | Error message with status 35, RC 12 |
| Missing `out` folder | Error message with status 35 on the report file, RC 12 |

## Program structure

| Paragraph | Purpose |
|---|---|
| `0000-MAIN` | Controls the flow: initialise, process each record, terminate |
| `1000-INITIALIZE` | Opens both files, gets the run date, does the priming read |
| `2000-PROCESS` | Handles one account: page break check, totals, flag, detail line, next read |
| `3000-TERMINATE` | Prints the totals, closes both files, shows the record count |
| `4000-PRINT-HEADINGS` | Starts a new page and prints the three heading lines |
| `5000-PRINT-TOTALS` | Prints the footer, starting a new page first if it would not fit |
| `8000-READ-ACCOUNT` | Reads the next account and checks the file status |
| `8100-WRITE-LINE` | Writes a line after a given number of lines |
| `8110-WRITE-NEW-PAGE` | Writes a line at the top of a new page |
| `8190-CHECK-WRITE` | Checks the status of the last write |

## What I learned

- Linking a program to files: `SELECT ... ASSIGN`, `FD` and record layouts with level numbers
- `ORGANIZATION IS LINE SEQUENTIAL` for text files (plain `SEQUENTIAL` on the mainframe)
- The priming-read pattern, and why the `READ` must be the last statement of the processing paragraph
- `FILE STATUS` codes, checking every `OPEN`, `READ`, `WRITE` and `CLOSE`, and `EVALUATE TRUE`
- `RETURN-CODE` and the 0 / 4 / 8 / 12 convention used by batch schedulers
- The standard batch structure: initialise, process, terminate
- Building report lines in WORKING-STORAGE with `FILLER` and edited fields, then `WRITE ... FROM`
- `FUNCTION CURRENT-DATE` and reference modification `(start:length)`
- Page breaks with a line counter, the "99 trick" and `WRITE ... AFTER ADVANCING PAGE / n LINES`
- Accumulators, signed totals and sizing a field for the worst case
- Control totals and reconciling them against an independent calculation
- Why a field reused for every record must be reset in every branch of an `IF`
- How one width change has to be made consistently everywhere it is used

## Possible improvements

- One shared error paragraph (`9999-ABEND`) that closes open files before stopping
- Subtotals per branch and per account type (control breaks, covered in Program 5)
- Sort the listing by branch before printing
- Show dates in French format (DD/MM/YYYY)