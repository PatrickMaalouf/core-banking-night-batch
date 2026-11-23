# COBOL Practice: A Small Core-Banking Batch System

Five COBOL programs that together form a simplified bank's night batch: validating the day's transactions, applying them to the customer accounts, and running month-end interest with a branch report. Each program builds on the one before, and the last three run as one chained job, stopping automatically if any step fails. Every program checks its own control totals, and the money reconciles to the cent from the first program to the last.

Built with GnuCOBOL on Linux, in fixed-format COBOL so the same habits carry over to IBM i and z/OS.

## The programs

| # | Program | What it does | Key techniques |
|---|---|---|---|
| 1 | [Loan repayment calculator](program1/) (`LOANCALC`) | Interactive loan calculator with a month-by-month amortization schedule | Numeric and edited pictures, input validation loops, `COMPUTE ROUNDED`, `ON SIZE ERROR`, final-payment rounding adjustment |
| 2 | [Customer account listing](program2/) (`ACCLIST`) | Paginated report of all customer accounts, with totals and flagged overdrafts | Sequential files, `FILE STATUS`, priming read, page breaks, control totals, return codes |
| 3 | [Daily transaction validation](program3/) (`TRNVALID`) | Checks every transaction against eight business rules, splits valid from rejected, prints a control report | 88-levels, `EVALUATE`, `IS NUMERIC`, `REDEFINES`, leap years, `OCCURS` tables, shared abend routine, balancing |
| 4 | [Master file update](program4/) (`MASTUPD`) | Applies the valid transactions to the account master and writes a new master, an audit trail and an overdraft report | Copybooks, the balance-line algorithm with `HIGH-VALUES`, transfers as debit and credit legs, overdraft rules, 4-way balancing |
| 5 | [Month-end interest](program5/) (`MTHEND`, `INTCALC`) | Calculates and posts interest using a tiered rate table, and prints a branch report with subtotals | `SEARCH` and `SEARCH ALL`, `CALL` and `LINKAGE SECTION`, a unit-test driver, the `SORT` verb, multi-level control breaks |

Each program folder has its own README with the record layouts, rules, tests and sample output.

## The night batch

```
                    ┌──────────────────────┐
  TRANS.DAT ───────►│ Program 3  TRNVALID  │──► REJECTS.DAT, control report
                    └──────────┬───────────┘
                               │ VALID.DAT (+ transfer credit legs)
                               ▼
                    ┌──────────────────────┐
                    │ sort by account      │   (DFSORT step on z/OS)
                    └──────────┬───────────┘
                               ▼
  ACCOUNTS.DAT ────►┌──────────────────────┐
  (old master)      │ Program 4  MASTUPD   │──► AUDIT.RPT, OVERDRAFT.RPT
                    └──────────┬───────────┘
                               │ NEWMAST.DAT
                               ▼
  PARMS, RATES, ───►┌──────────────────────┐
  BRANCHES          │ Program 5  MTHEND    │──► BRANCH.RPT
                    │   CALL INTCALC       │
                    └──────────┬───────────┘
                               ▼
                          INTMAST.DAT
```

`run-batch.sh` runs the steps in order and checks each step's return code before starting the next, the way a scheduler such as Control-M runs a JCL job:

| RC | Meaning | Batch |
|---|---|---|
| 0 | OK | continues |
| 4 | OK, with items to review (rejects, unmatched transactions, refused debits) | continues |
| 8 | control totals out of balance | **stops** |
| 12 | abend (a file problem or invalid parameters) | **stops** |

So no step ever works on data that might be wrong. The script's own return code is the highest step RC.

## End-to-end reconciliation

Every program proves that its output is fully explained by its input, and the totals line up across programs:

| Point in the batch | Total balance | Checked by |
|---|---|---|
| Account master before the batch | 1,124,377.88 | Program 2's report and Program 4's old total |
| After the day's transactions | 1,097,936.29 | Program 4: old + credits − debits ± transfers = new |
| After month-end interest | 1,099,257.43 | Program 5: old + interest credited − charged = new; the branch report's grand total agrees |

Each total is also checked from outside COBOL with `awk` on the output file.

## Repository layout

```
cobol/
├── README.md            this file
├── run-batch.sh         runs Programs 3 → sort → 4 → 5 as one job
├── copybooks/           record layouts shared between programs
│   ├── ACCREC.cpy       customer account record (64 characters)
│   ├── TRANSREC.cpy     transaction record (52 characters)
│   └── INTPARM.cpy      parameter block for the INTCALC subprogram
├── program1/            loan calculator
├── program2/            account listing report
├── program3/            transaction validation
├── program4/            master file update
└── program5/            month-end interest, INTCALC subprogram and its test driver
```

Each program folder contains `src/` (COBOL source), `data/` (input files), `out/` (output files) and a `README.md`.

## Requirements

- [GnuCOBOL](https://gnucobol.sourceforge.io/) 3.x
- Linux with bash, `sort` and `awk` (tested on Ubuntu)

## Build and run

Compile everything, from the `cobol` folder:

```bash
(cd program1 && cobc -x -Wall -o loancalc src/loancalc.cbl)
(cd program2 && cobc -x -Wall -I ../copybooks -o acclist src/acclist.cbl)
(cd program3 && cobc -x -Wall -I ../copybooks -o trnvalid src/trnvalid.cbl)
(cd program4 && cobc -x -Wall -I ../copybooks -o mastupd src/mastupd.cbl)
(cd program5 && cobc -x -Wall -I ../copybooks -o mthend src/mthend.cbl src/intcalc.cbl)
(cd program5 && cobc -x -Wall -I ../copybooks -o drvint src/drvint.cbl src/intcalc.cbl)
mkdir -p program{2,3,4,5}/out
```

Run the unit test for the interest subprogram, then the whole night batch:

```bash
(cd program5 && ./drvint)
./run-batch.sh; echo "BATCH RC=$?"
```

Expected: `DRVINT: ALL TESTS PASSED`, then steps VALIDATE 4, SORT 0, UPDATE 4, COPYMAST 0, MONTHEND 0, and `BATCH RC=4`.

Programs 1 and 2 run on their own:

```bash
(cd program1 && ./loancalc)
(cd program2 && ./acclist && less out/ACCLIST.RPT)
```

## Design principles used throughout

- **Validate before computing.** Arithmetic only ever runs on data already proven numeric, so a bad record is rejected with a reason instead of causing a data exception (S0C7 on z/OS).
- **Check every file operation.** Every `OPEN`, `READ`, `WRITE` and `CLOSE` checks its file status. One shared abend paragraph closes whatever is open, sets RC 12 and stops.
- **Balance everything.** Every program counts and totals what it reads and writes, and refuses to report success unless every record and every cent is accounted for.
- **Meaningful return codes.** 0 / 4 / 8 / 12, so a scheduler can decide what happens next.
- **No magic numbers.** Limits such as the ATM limit, the overdraft limit and lines per page are named fields; interest rates and branch names come from files.
- **Share layouts, don't copy them.** Record layouts and the subprogram interface live in copybooks used by every program that needs them.
- **Test the edges.** Every rule is tested on its boundaries (exactly 1,000.00 versus 1,000.01, exactly −500.00 versus −500.01, 29 February in leap and non-leap years), along with empty files, missing files and deliberately broken code to prove the checks catch it.

## What's next

- Run the validation program on IBM i (PUB400) as ILE COBOL.
- Rewrite `run-batch.sh` as JCL with a DFSORT step on z/OS (IBM Z Xplore).
- Rewrite `INTCALC` in Java and prove it gives identical results on the same test cases.