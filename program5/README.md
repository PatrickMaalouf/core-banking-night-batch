# Program 5: Month-End Interest and Branch Report (COBOL)

A batch COBOL program that runs at the end of each month. It calculates interest on every account using a tiered rate table, posts it to the balances, writes a new master file, and produces a branch report with subtotals per account type, branch totals and a grand total. The interest calculation is a separate, unit-tested subprogram. It's the last of five banking-themed COBOL practice programs, and it completes the night batch.

## Where it fits in the night batch

```
TRANS.DAT ──► Program 3 (TRNVALID) ──► VALID.DAT ──► sort ──► Program 4 (MASTUPD) ──► NEWMAST.DAT
                                                                                          │
                                                                                          ▼
PARMS.DAT, RATES.DAT, BRANCHES.DAT ────────────────────────────►  Program 5 (MTHEND) ──► INTMAST.DAT
                                                                     │  CALL INTCALC  ──► BRANCH.RPT
```

The whole batch runs from `../run-batch.sh` (see below).

## What it does

1. Reads the month-end **business date** from `PARMS.DAT` and checks that it is a real date and the last day of a month.
2. Loads the interest rates and the branch names into tables in memory, checking for empty files, full tables and branches out of order.
3. For each account in Program 4's new master:
   - finds its rate in the rate table (by account type and balance tier)
   - calls the subprogram `INTCALC` to calculate the month's interest
   - posts the interest to the balance (negative interest is a charge)
   - writes the account to `INTMAST.DAT`, still in account number order
   - passes a copy to an internal sort
4. Gets the accounts back from the sort in branch, type and account order, and prints the branch report with control breaks.
5. Checks that every account and every cent is accounted for, in both the file and the report, and sets the return code.

## Interest rules

The rates come from `RATES.DAT`, so they can change without changing the program. Each row means "for this account type, any balance up to this amount". Within a type, rows are in ascending order and the first row that fits wins.

| Type | Balance up to | Annual rate | Meaning |
|---|---|---|---|
| C | −0.01 | 12.000% | overdrawn current account: interest is charged |
| C | 99,999,999.99 | 0.000% | current accounts earn nothing |
| S | −0.01 | 0.000% | an overdrawn savings account earns nothing |
| S | 9,999.99 | 2.000% | small savings |
| S | 99,999,999.99 | 2.500% | savings of 10,000.00 or more |

```
interest = balance × annual rate ÷ 100 × days ÷ 365   (rounded)
```

The number of days is the day part of the month-end date (30 for 30 November). For simplicity, interest is calculated on the month-end balance for the whole month; real banks add up interest on each day's balance.

An account type with no rate gets no interest and a warning (RC 4).

## The INTCALC subprogram

`INTCALC` calculates interest for one account. It has no files and no displays: it gets numbers in and gives numbers back, so it can be tested on its own and reused by any program.

The caller and the subprogram share one parameter block, the copybook `INTPARM`, so their layouts can never disagree:

| Field | Direction | Picture | Meaning |
|---|---|---|---|
| `IP-BALANCE` | in | `S9(8)V99` | account balance |
| `IP-ANNUAL-RATE` | in | `99V999` | annual rate in percent |
| `IP-DAYS` | in | `99` | number of days (1–31) |
| `IP-INTEREST` | out | `S9(8)V99` | interest, negative for a charge |
| `IP-STATUS` | out | `XX` | `00` OK, `04` bad input, `08` result too large |

Parameters are passed by reference: `INTCALC` writes its results directly into the caller's fields. It ends with `GOBACK`, never `STOP RUN`, which would end the whole run.

`DRVINT` is a test driver that calls `INTCALC` with known inputs, checks each result, prints PASS or FAIL, and returns RC 8 if any test fails.

## Requirements

- [GnuCOBOL](https://gnucobol.sourceforge.io/) 3.x
- Linux (tested on Ubuntu)
- The shared copybooks in `../copybooks` (`ACCREC`, `INTPARM`)

## Build and run

From the `program5` folder:

```bash
cd program5
mkdir -p out

# Test the subprogram first
cobc -x -Wall -I ../copybooks -o drvint src/drvint.cbl src/intcalc.cbl
./drvint; echo "RC=$?"

# The month-end run (Program 4's new master as input)
cp ../program4/out/NEWMAST.DAT data/ACCOUNTS.DAT
cobc -x -Wall -I ../copybooks -o mthend src/mthend.cbl src/intcalc.cbl
./mthend; echo "RC=$?"
```

Compiling both source files together links `INTCALC` into the executable. Alternatively, `INTCALC` can be compiled as a separate module (`cobc -m -o INTCALC.so src/intcalc.cbl`) and loaded when it is called; if the module is missing, the run fails with "module not found", the equivalent of an S806 abend on z/OS.

Add `-debug` while testing, so a table subscript or index out of range stops the program with a clear message.

## Running the whole night batch

From the `cobol` folder, after compiling Programs 3, 4 and 5:

```bash
./run-batch.sh; echo "BATCH RC=$?"
```

| Step | Does | Normal RC |
|---|---|---|
| VALIDATE | Program 3 | 4 (rejects to review) |
| SORT | sorts valid transactions and credit legs by account | 0 |
| UPDATE | Program 4 | 4 (unmatched and refused debits to review) |
| COPYMAST | passes Program 4's new master to Program 5 | 0 |
| MONTHEND | Program 5 | 0 |

A step with RC 0 or 4 lets the batch continue. A step with RC 8 or more stops it, so no later step works on data that might be wrong. The script's own RC is the highest step RC. Each step corresponds to an `EXEC PGM=` step in JCL, and the RC test to JCL's `IF (RC < 8)` or `COND`.

## Files

| File | Direction | Description |
|---|---|---|
| `data/PARMS.DAT` | input | Month-end business date, YYYYMMDD |
| `data/RATES.DAT` | input | Rate tiers: type (1), maximum balance with trailing sign (11), rate with 3 decimals (5) |
| `data/BRANCHES.DAT` | input | Branch code (4) and name (26), in ascending code order |
| `data/ACCOUNTS.DAT` | input | Program 4's new master (copybook `ACCREC`) |
| `out/INTMAST.DAT` | output | Master with interest posted, still in account number order |
| `out/BRANCH.RPT` | output | Branch report with control breaks |

## Sample output

```
MTHEND: MONTH-END DATE    : 2026/11/30
MTHEND: ACCOUNTS READ     :        32
MTHEND: ACCOUNTS WRITTEN  :        32
MTHEND: WARNINGS          :         0
MTHEND: INTEREST CREDITED :          1,340.04
MTHEND: INTEREST CHARGED  :             18.90
MTHEND: SORT RELEASED     :        32
MTHEND: SORT RETURNED     :        32
MTHEND: OLD BALANCE TOTAL :         1,097,936.29
MTHEND: EXPECTED TOTAL    :         1,099,257.43
MTHEND: NEW BALANCE TOTAL :         1,099,257.43
MTHEND: CONTROL TOTALS IN BALANCE
```

Branch report extract:

```
BRANCH LYO2  LYON PART-DIEU
    ACCOUNT     CUSTOMER NAME                   BALANCE BEFORE      INTEREST    BALANCE AFTER
    1000000003  KARIM HADDAD                             34.25          0.00            34.25
    1000000008  THOMAS PETIT                          9,740.60          0.00         9,740.60
    1000000012  ANTOINE BONNET                          313.78-         3.09-          316.87-
    1000000019  SARAH ANDRE                          57,073.06          0.00        57,073.06
    1000000028  VICTOR LEGRAND                        1,103.24-        10.88-        1,114.12-
      CURRENT ACCOUNTS                  5 ACCS       65,430.89         13.97-       65,416.92
    1000000015  CHLOE ROUSSEAU                       50,302.55        103.36        50,405.91
    1000000022  PAUL BLANC                            3,807.77          6.26         3,814.03
    1000000025  MANON GARNIER                        22,882.39         47.02        22,929.41
      SAVINGS ACCOUNTS                  3 ACCS       76,992.71        156.64        77,149.35
    TOTAL BRANCH LYO2                   8 ACCS      142,423.60        142.67       142,566.27

...

    GRAND TOTAL                        32 ACCS    1,097,936.29      1,321.14     1,099,257.43
```

## Control breaks

The report is driven by the sorted records. A break happens when a key changes compared with the previous record:

| Change | Action |
|---|---|
| first record | start the first branch |
| branch changed | end the type, end the branch, start the new branch |
| only the type changed | end the type |
| after the last record | end the last type and the last branch, then print the grand total |

The branch test comes before the type test, because a branch change always ends the type too. Each "end" prints the group's totals, adds them to the next level up, and resets them. Subtotals use the previous record's key, because the current record already belongs to the next group.

## Control totals and return codes

| Check | Catches |
|---|---|
| old balances + interest credited − interest charged = new balances | an error in posting interest |
| accounts read = written = released to the sort = returned = in the report | an account lost anywhere, including in the sort |
| report grand totals = old and new balance totals | the report not matching the master file |
| report grand interest = credited − charged | an error in the report's subtotals |

| RC | Meaning |
|---|---|
| 0 | in balance, no warnings |
| 4 | in balance, with accounts that had no rate (no interest posted) |
| 8 | out of balance: the new master or the report must not be used |
| 12 | abend: a file problem, a bad business date, empty or full tables, branches out of order, or an INTCALC error |

## Reconciliation

```bash
awk '{ v = substr($0,46,10) / 100; if (substr($0,56,1) == "-") v = -v; t += v }
     END { printf "%.2f\n", t }' out/INTMAST.DAT
```

It must print `1099257.43`, the program's new balance total and the report's grand total. The old total, 1,097,936.29, is Program 4's new balance total.

## Tests

| Test | Expected result |
|---|---|
| Normal run | 32 accounts, 1,340.04 credited, 18.90 charged, in balance, RC 0 |
| DRVINT | all 6 cases pass (including a charge on a negative balance and 0 days → status 04) |
| Rate boundaries | savings 9,999.99 → 2.000%, 10,000.00 → 2.500%; current −0.01 → 12.000%, 0.00 → 0.000% |
| Branch lookup | first, middle and last branch found; unknown code → "UNKNOWN BRANCH" |
| Month-end date 20261129 | "not the last day of a month", RC 12 |
| Month-end date 20280229 / 20270229 | accepted (leap year) / rejected (invalid date) |
| Invalid or missing business date | RC 12 |
| Account type with no rate | warning, no interest posted, RC 4 |
| Rate table too small | "rate table full", RC 12 |
| Empty rates or branches file | clear message, RC 12 |
| Branches out of order | "branches out of order", RC 12 |
| Report interest no longer added up (one line commented out) | report out of balance, RC 8 |
| Program 4 out of balance in the batch | batch stops at UPDATE, MONTHEND does not run |

## Program structure

| Paragraph | Purpose |
|---|---|
| `0000-MAIN` | Initialise, run the SORT (with the processing in its input procedure), terminate |
| `1000-INITIALIZE` | Business date, tables, open the master, new master and report |
| `1100-READ-PARMS` | Reads and checks the month-end date |
| `1200-LOAD-RATES` | Loads the rate table |
| `1250-LOAD-BRANCHES` | Loads the branch table, checking the order |
| `2000-PROCESS` | One account: interest, posting, write, release to the sort |
| `2100-CALC-INTEREST` | Finds the rate and calls `INTCALC` |
| `2200-POST-INTEREST` | Adds the interest to the balance and to the totals |
| `2300-RELEASE-SORT-REC` | Passes the account, with balance before, interest and balance after, to the sort |
| `3000-TERMINATE` | Closes the files, shows the totals, checks the balance, sets the RC |
| `3200-CHECK-BALANCE` | The balancing checks |
| `3300-SET-RETURN-CODE` | Sets RC 8, 4 or 0 |
| `4100-FIND-RATE` | Rate lookup (`SEARCH`) |
| `4200-FIND-BRANCH` | Branch name lookup (`SEARCH ALL`) |
| `5000-SORT-INPUT` | Sort input procedure: the month-end processing loop |
| `6000-SORT-OUTPUT` | Sort output procedure: the branch report |
| `6100-CHECK-BREAKS` | Decides which groups end and start |
| `6200-PRINT-DETAIL` | One account line |
| `6300-START-BRANCH` | Branch heading and column headings |
| `6400-END-TYPE` | Account type subtotal |
| `6500-END-BRANCH` | Branch total |
| `6600-PRINT-GRAND-TOTAL` | Grand total |
| `6900-RETURN-SORT-REC` | Gets the next record from the sort |
| `8000-READ-MASTER` | Reads the next account |
| `8200-WRITE-INTMAST` | Writes the account to the new master |
| `8300-WRITE-REPORT` | Writes a report line |
| `9999-ABEND` | Closes any open files, sets RC 12 and stops |

## What I learned

- A business date from a parameter file instead of the system clock, so runs can be repeated
- Date arithmetic with `INTEGER-OF-DATE` and `DATE-OF-INTEGER` (checking for the last day of a month, leap years included)
- Loading tables from files with `OCCURS DEPENDING ON`, and guarding against empty and full tables
- `SEARCH` (linear, any condition, `SET` the index first) versus `SEARCH ALL` (binary, sorted equality keys, order checked while loading)
- Subprograms: `CALL ... USING`, `LINKAGE SECTION`, `PROCEDURE DIVISION USING`, passing by reference, `GOBACK` versus `STOP RUN`
- A shared copybook as the interface between caller and subprogram
- A status field for a subprogram that cannot display or stop the run
- Writing a unit-test driver that checks its own results and returns a failing RC
- Static linking versus dynamic modules, and what causes "module not found" (S806 on z/OS)
- The `SORT` verb with `SD`, `RELEASE`, `RETURN`, input and output procedures, and keeping the master in its own order
- Multi-level control breaks: comparing with the previous key, the final break after the loop, rolling totals up and resetting them
- `STRING ... DELIMITED BY SIZE` to build text
- Balancing a report against the data it reports on
- Chaining programs with return codes in a script, like steps in a JCL job
- Reading a runtime error and its call stack, and recognising an RC the program did not set itself
- Lines past column 72 and empty `WHEN`s (which become stacked `WHEN`s) as silent traps

## Possible improvements

- Interest on daily balances instead of the month-end balance
- A page break per branch, with headers on every page
- Read the rate table from a database instead of a file
- Rewrite `INTCALC` in Java and prove identical results using `DRVINT`'s test cases
- Rewrite `run-batch.sh` as JCL with a DFSORT step on z/OS