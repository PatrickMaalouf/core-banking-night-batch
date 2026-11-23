#!/bin/bash
# Night batch: validate -> sort -> update -> month-end interest
# Each step's return code decides whether the next step runs:
#   0 or 4 = carry on, 8 or more = stop the batch

cd "$(dirname "$0")" || exit 16
MAXRC=0

run_step() {
    local name=$1
    shift
    echo "=== STEP $name: START"
    "$@"
    local rc=$?
    echo "=== STEP $name: ENDED RC=$rc"
    if [ "$rc" -gt "$MAXRC" ]; then MAXRC=$rc; fi
    if [ "$rc" -ge 8 ]; then
        echo "*** BATCH STOPPED AT STEP $name, RC=$rc ***"
        exit "$rc"
    fi
}

run_step VALIDATE  bash -c 'cd program3 && ./trnvalid > out/CONTROL.RPT'
run_step SORT      bash -c 'LC_ALL=C sort -k1.9,1.18 -k1.1,1.8 \
                       program3/out/VALID.DAT program4/data/EXTRA.DAT \
                       > program4/data/VALID.DAT'
run_step UPDATE    bash -c 'cd program4 && ./mastupd'
run_step COPYMAST  cp program4/out/NEWMAST.DAT program5/data/ACCOUNTS.DAT
run_step MONTHEND  bash -c 'cd program5 && ./mthend'

echo "=== BATCH COMPLETED, HIGHEST RC=$MAXRC"
exit "$MAXRC"