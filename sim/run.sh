#!/bin/bash
# Compile + run one test.
# Usage: ./run.sh                               (ral_test, seed 1)
#        ./run.sh apb_rand_test 3                (random test, seed 3)
#        ./run.sh ral_test 1 +define+DUT_BUG      (inject DUT bug)
#        ./run.sh apb_rand_test 3 "+define+DUT_BUG +define+FIX_DATA"
#        ./run.sh apb_rand_test 3 +define+WAIT_STATES    (DUT inserts 0~3 wait cycles)
#        ./run.sh apb_passive_test                (agent passive, tb ext_master drives)

TEST=${1:-ral_test}
SEED=${2:-1}
DEFS=${3:-}
LOG=${TEST}_s${SEED}.log

rm -rf simv simv.daidir csrc
vcs -full64 -sverilog -ntb_opts uvm-1.2 -kdb -debug_access+all -timescale=1ns/1ps     $DEFS -f filelist.f -l comp.log || { echo "COMPILE FAILED"; exit 1; }

./simv +UVM_TESTNAME=$TEST +ntb_random_seed=$SEED -l $LOG > /dev/null
grep -E "\[(SCB|COV)\] (pass|total)|UVM_(ERROR|FATAL) :" $LOG
echo "log: $LOG"
