# Program 1: Loan Repayment Calculator (COBOL)

An interactive COBOL program that calculates the monthly repayment on a bank loan and prints a full month-by-month amortization schedule. It's the first of five banking-themed COBOL practice programs.

## What it does

1. Asks for the loan amount, the annual interest rate and the term in months.
2. Validates each value and asks again until it is valid.
3. Calculates the monthly payment with the standard annuity formula.
4. Shows a summary: monthly payment, total repaid and total interest.
5. Prints the repayment schedule, with interest, principal and remaining balance for every month.
6. Adjusts the final payment so the balance ends at exactly 0.00.

## Requirements

- [GnuCOBOL](https://gnucobol.sourceforge.io/) 3.x
- Linux (tested on Ubuntu)

## Build and run

```bash
cd src
cobc -x -Wall loancalc.cbl
./loancalc
```

## Input rules

| Input | Rule |
|---|---|
| Loan amount | a number above 0 and at most 9,999,999.99 |
| Annual rate (%) | a number from 0 to 30; 0 is allowed (interest-free loan) |
| Term (months) | a number from 1 to 360 |

Invalid input shows a specific error message and the question is asked again.

## Formula

```
                P × r
M = ─────────────────────
      1 − (1 + r) ^ (−n)
```

- M: monthly payment
- P: loan amount
- r: monthly rate = annual rate ÷ 100 ÷ 12
- n: number of months

When the rate is 0, the payment is P ÷ n.

Each month, interest = remaining balance × r, principal = payment − interest, and the new balance = balance − principal. In the last month, the payment is the remaining balance plus that month's interest, so the loan ends at exactly 0.00.

## Sample output

```
==============================
LOAN CALCULATOR
==============================
Enter the principal amount: 10000
Enter the annual interest rate (as a percentage): 5
Enter the number of months for repayment: 12
Principal Amount:    10,000.00
Annual Interest Rate:  5.000
Number of Months:  12
Monthly Payment:       856.07
Total Repaid:      10,272.84
Total Interest Paid:         272.84
PAYMENT SCHEDULE
Month    Payment    Interest    Principal   Balance
  1       856.07       41.67      814.40    9,185.60
  2       856.07       38.27      817.80    8,367.80
  3       856.07       34.87      821.20    7,546.60
...
 11       856.07        7.09      848.98      852.57
 12       856.12        3.55      852.57        0.00
```

## Program structure

| Paragraph | Purpose |
|---|---|
| `0000-MAIN` | Controls the flow of the program |
| `1000-PRINT-TITLE` | Prints the title banner |
| `2000-GET-USER-INPUT` | Runs each input loop until the value is valid |
| `2100-GET-PRINCIPAL` | Reads and validates the loan amount |
| `2200-GET-ANNUAL-RATE` | Reads and validates the annual rate |
| `2300-GET-MONTHS` | Reads and validates the term |
| `3000-SHOW-USER-INPUT` | Displays the validated input |
| `4000-CALCULATE` | Calculates the payment, total repaid and total interest |
| `5000-SHOW-SUMMARY` | Displays the summary |
| `6000-SHOW-SCHEDULE` | Prints the schedule header and runs the monthly loop |
| `6100-SHOW-MONTH` | Calculates and prints one month, with the final-payment adjustment |

## What I learned

- The four COBOL divisions and fixed-format columns (Area A and Area B)
- Numeric pictures: `9`, `V` (implied decimal point) and `S` (sign)
- Edited pictures for display: `Z`, `,`, `.` and a trailing `-`
- Reading input safely with `ACCEPT`, `FUNCTION TEST-NUMVAL` and `FUNCTION NUMVAL`
- Validation loops with `PERFORM ... UNTIL` and 88-level condition names
- `PERFORM ... VARYING` as a counting loop
- `COMPUTE` with `ROUNDED`, `ON SIZE ERROR` and `END-COMPUTE`
- Why intermediate fields need enough decimal places (the monthly rate uses 9)
- Why money fields need `S`: an unsigned field silently drops the minus sign
- Rounding drift, and the final-payment adjustment banks use to fix it
- The one-period-per-paragraph style, which avoids ending an `IF` early by mistake

## Possible improvements

- Make "Total repaid" include the final-payment adjustment
- Add an optional extra monthly payment and show how many months it saves
- Let the user choose the currency symbol