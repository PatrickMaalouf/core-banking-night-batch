# Program 4: Master File Update (COBOL)

A batch COBOL program that applies the day's validated transactions to the customer account master and writes a new master file with updated balances. It uses the **balance-line algorithm** (match-merge): two files sorted by account number, read side by side in a single pass. It enforces overdraft rules, writes an audit trail of every balance change, and proves with a balancing check that every cent is explained. It's the fourth of five banking-themed COBOL practice programs.

## Where it fits in the night batch

```
TRANS.DAT ──► Program 3 (TRNVALID) ──► VALID.DAT (+ transfer credit legs)
                                            │
                                            ▼
                                       sort by account
                                            │
ACCOUNTS.DAT (old master) ──────────►  Program 4 (MASTUPD) ──► NEWMAST.DAT (new master)
                                                            ──► AUDIT.RPT
                                                            ──► OVERDRAFT.RPT
```

On z/OS, the sort is a separate DFSORT step between the two programs: `SORT FIELDS=(9,10,CH,A,1,8,CH,A)`.

## What it does

1. Opens the old master, the sorted transactions and three output files, checking every file operation.
2. Matches transactions to accounts with the balance-line algorithm (see below).
3. Applies each matched transaction to the account in memory:
   - deposits (DP), interest (IN) and transfer credits (TC) are added
   - withdrawals (WD) and fees (FE) are subtracted, unless they break the overdraft rules
   - transfer debits (TF) are subtracted
4. Writes every account, changed or not, to the new master.
5. Reports transactions whose account does not exist (unmatched).
6. Writes refused debits to the overdraft report.
7. Writes an audit trail: opening balance, every movement with the balance after it, and closing balance, for each account that changed.
8. Checks that old balances + movements = new balances, and sets the return code.

## The balance-line algorithm

Both files are sorted by account number. The program keeps one current record from each file and compares their keys:

| Comparison | Meaning | Action |
|---|---|---|
| master < transaction | no (more) transactions for this account | write the master, read the next master |
| master = transaction | the transaction belongs to this account | apply it, read the next transaction (keep the master) |
| master > transaction | the account does not exist | report it as unmatched, read the next transaction |

When a file ends, its key is set to `HIGH-VALUES`, which is higher than any account number. The same three rules then flush out the rest of the other file, with no special cases. The loop stops when both keys are `HIGH-VALUES`.

Each file is read exactly once, from start to finish, so the program handles any number of accounts using almost no memory.

## Transfers

A transfer moves money between two accounts, but the balance line visits each account only once, in order. So Program 3 writes each valid transfer as two legs:

- **TF** (debit leg) on the source account
- **TC** (credit leg) on the target account, with the same ID, amount and date

The file is then sorted by account, so each leg arrives with its own account. `TC` is not a valid input type in Program 3, so a credit leg can only be created by the bank's own processing, never sent in from outside.

## Overdraft rules

| Account type | Rule |
|---|---|
| Savings (`S`) | a debit is refused if the balance would go below 0.00 |
| Current (`C`) | a debit is refused if the balance would go below the overdraft limit of −500.00 (exactly −500.00 is allowed) |

The rules apply to withdrawals and fees. Transfers are not checked here: in real banks, funds for transfers are checked online when the customer makes them, and refusing only the debit leg in batch could leave a credit leg already posted. Each debit is checked against the balance left by the previous transaction on the same account.

## Requirements

- [GnuCOBOL](https://gnucobol.sourceforge.io/) 3.x
- Linux (tested on Ubuntu)
- The shared copybooks in `../copybooks`

## Build and run

From the `program4` folder:

```bash
cd program4
mkdir -p out

# 1. Sort Program 3's valid file (plus the extra test file) into account order
LC_ALL=C sort -k1.9,1.18 -k1.1,1.8 ../program3/out/VALID.DAT data/EXTRA.DAT > data/VALID.DAT

# 2. Compile and run the update
cobc -x -Wall -I ../copybooks -o mastupd src/mastupd.cbl
./mastupd; echo "RC=$?"
```

Never sort a file into itself (`sort f > f`): the shell empties the output file before `sort` reads it.

## Files

| File | Direction | Description |
|---|---|---|
| `data/ACCOUNTS.DAT` | input | Old master, 64-character records sorted by account (copybook `ACCREC`) |
| `data/VALID.DAT` | input | Valid transactions and transfer credit legs, sorted by account then transaction ID (copybook `TRANREC`) |
| `data/EXTRA.DAT` | test input | Three extra transactions to test the overdraft rules |
| `out/NEWMAST.DAT` | output | New master, same layout as the old one, with updated balances |
| `out/AUDIT.RPT` | output | Audit trail of every balance change |
| `out/OVERDRAFT.RPT` | output | Debits refused by the overdraft rules |

## Control totals and return codes

At the end, the program checks:

| Check | Catches |
|---|---|
| old balances + credits − debits − transfers out + transfers in = new balances | any error in applying money |
| transfers out = transfers in | a lost transfer leg (for example, a credit to an account that does not exist) |
| masters read = masters written | an account lost or duplicated |
| transactions read = matched + unmatched | a transaction that went nowhere |

Refused debits and unmatched transactions are not in the equation, because they never changed a balance.

| RC | Meaning |
|---|---|
| 0 | in balance, nothing to review |
| 4 | in balance, with unmatched transactions or refused debits to review |
| 8 | out of balance: the new master must not be used |
| 12 | abend: a file could not be opened, read, written or closed (open files are closed first) |

## Sample output

```
MASTUPD: MASTERS READ      :        32
MASTUPD: MASTERS WRITTEN   :        32
MASTUPD: TRANSACTIONS READ :        23
MASTUPD: MATCHED           :        22
MASTUPD: UNMATCHED         :         1
MASTUPD: TRANSFERS OUT     :          2,600.00
MASTUPD: TRANSFERS IN      :          2,600.00
MASTUPD: TOTAL CREDITS     :          8,457.93
MASTUPD: TOTAL DEBITS      :         34,899.52
MASTUPD: REFUSED DEBITS    :         3
MASTUPD: AMOUNT REFUSED    :         30,200.01
MASTUPD: ACCOUNTS UPDATED  :        17
MASTUPD: OLD BALANCE TOTAL :         1,124,377.88
MASTUPD: EXPECTED TOTAL    :         1,097,936.29
MASTUPD: NEW BALANCE TOTAL :         1,097,936.29
MASTUPD: CONTROL TOTALS IN BALANCE
```

Audit report extract:

```
ACCOUNT 1000000003  KARIM HADDAD                    C    OPENING BALANCE         450.75-
    20261005  DP  DEPOSIT       +        500.00          49.25
    20261006  FE  FEE           -         15.00          34.25
                                CLOSING BALANCE          34.25

ACCOUNT 1000000013  JULIE LAMBERT                   C    OPENING BALANCE      31,529.52
    20261035  WD  WITHDRAWAL    -     32,029.52         500.00-
    20261036  FE  FEE                      0.01         500.00-  REFUSED: OVERDRAFT LIMIT EXCEEDED
                                CLOSING BALANCE         500.00-

*** NO SUCH ACCOUNT  1000000099  20261031  DP        500.00  NOT APPLIED
```

## Reconciliation

The new master's total is checked from outside the program:

```bash
awk '{ v = substr($0,46,10) / 100; if (substr($0,56,1) == "-") v = -v; t += v }
     END { printf "%.2f\n", t }' out/NEWMAST.DAT
```

It must match the program's new balance total (1,097,936.29). The old balance total (1,124,377.88) matches the total printed by Program 2's report.

## Tests

| Test | Expected result |
|---|---|
| Normal run | 22 matched, 1 unmatched, 3 refused, 17 accounts updated, in balance, RC 4 |
| Account with two transactions (account 3) | both applied in order: −450.75 + 500.00 − 15.00 = 34.25 |
| Transfer 5 → 7 and 25 → 26 | debit and credit legs both applied, transfers out = transfers in = 2,600.00 |
| Savings withdrawal past zero (20261034) | refused, balance unchanged |
| Current account down to exactly −500.00 (20261035) | allowed |
| Fee taking it to −500.01 (20261036) | refused, checked against the balance left by 20261035 |
| Current account already past the limit (20261030) | refused |
| Account not in the master (1000000099) | unmatched, not applied, in the audit report |
| Empty transaction file | all accounts copied unchanged |
| Empty master file | every transaction unmatched |
| Both files empty | loop never runs, no crash |
| Credit total no longer counted (one line commented out) | out of balance, RC 8 |
| Audit file never opened | status 48 on the first write, files closed, RC 12 |

## Program structure

| Paragraph | Purpose |
|---|---|
| `0000-MAIN` | Runs the balance-line loop until both keys are `HIGH-VALUES` |
| `1000-INITIALIZE` | Opens the five files and reads the first record of each input |
| `2000-PROCESS` | Compares the two keys and takes one of the three actions |
| `2100-WRITE-MASTER` | Closes the account's audit block (if touched) and writes it to the new master |
| `2200-APPLY-TRANS` | Applies one transaction to the account in memory and writes its audit line |
| `2210-APPLY-DEBIT` | Applies a withdrawal or fee, unless it breaks the overdraft rules |
| `2290-BALANCE-OVERFLOW` | A balance would exceed its field: stops the run |
| `2300-UNMATCHED-TRANS` | Reports a transaction whose account does not exist |
| `3000-TERMINATE` | Closes the files, checks the balance, shows the totals, sets the return code |
| `3200-CHECK-BALANCE` | The four balancing checks |
| `3300-SET-RETURN-CODE` | Sets RC 8, 4 or 0 |
| `7100-AUDIT-OPEN-ACCOUNT` | First transaction for an account: opening balance line |
| `7200-AUDIT-TRANS` | One audit line per transaction, with the balance after it |
| `7300-AUDIT-CLOSE-ACCOUNT` | Closing balance line |
| `8000-READ-MASTER` | Reads the next master; `HIGH-VALUES` at end of file |
| `8100-READ-TRANS` | Reads the next transaction; `HIGH-VALUES` at end of file |
| `8200-WRITE-NEWMAST` | Writes the current account to the new master |
| `8300-WRITE-OVERDRAFT` | Writes a refused debit to the overdraft report |
| `8400-WRITE-AUDIT` | Writes a line to the audit report |
| `9999-ABEND` | Closes any open files, sets RC 12 and stops |

## What I learned

- Copybooks (`COPY`) to share record layouts between programs, `-I` to tell the compiler where they are, and configuring the editor to find them too
- `COPY ... REPLACING LEADING ==TR-== BY ==LG-==` to reuse one layout under different names
- Proving a refactoring changed nothing by comparing outputs before and after
- The balance-line algorithm: matching two sorted files in one pass with a three-way key comparison
- `HIGH-VALUES` as an end-of-file key, so one loop handles every combination of files ending
- Changing the master record in memory and writing it before reading the next one
- `ADD` and `SUBTRACT` with `ON SIZE ERROR`, and signed balances
- Splitting transfers into debit and credit legs, with a sort step between programs (the DFSORT step on z/OS)
- `LC_ALL=C sort` with key positions, and why a file must never be sorted into itself
- Decisions that need both records at once (the account type and the transaction amount)
- Computing a result in a work field, checking it, and only then applying it
- Boundary tests on limits (exactly −500.00 allowed, −500.01 refused)
- An audit trail with a "first transaction for this account" flag (a control break)
- File status codes 35, 41, 42, 47 and 48
- A balancing equation from three independent sources, and checking it from outside with `awk`
- Reading conditions out loud to catch inverted logic (`TOUCHED` versus `UNTOUCHED`)

## Possible improvements

- Post unmatched transfer credits to a suspense account instead of leaving transfers out of balance
- Per-customer overdraft limits stored in the master record
- New-account (NA) and close-account (CL) transaction types
- Check that both input files are really in sequence, and abend if a key goes backwards
- Read the business date and the overdraft limit from a parameter file