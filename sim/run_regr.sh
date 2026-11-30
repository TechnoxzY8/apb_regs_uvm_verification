#!/bin/bash
# Regression: compile once, run several seeds, merge coverage with urg.
# Usage: ./run_regr.sh        (seeds 1..5, 20 transfers each)
#        ./run_regr.sh 10     (seeds 1..10)
#        ./run_regr.sh 5 +define+FIX_DATA
#        ./run_regr.sh 10 "+define+FIX_DATA +define+WAIT_STATES"

N_SEEDS=${1:-5}
DEFS=${2:-}                            # e.g. +define+FIX_DATA
CM="line+cond+branch"                 # code coverage types; covergroups always on

# 1. clean old results (stale simv.vdb caused URG-NVAT before)
rm -rf simv simv.daidir simv.vdb csrc urgReport logs
mkdir -p logs

# 2. compile once
vcs -full64 -sverilog -ntb_opts uvm-1.2 -kdb -debug_access+all -timescale=1ns/1ps \
    -cm $CM $DEFS -f filelist.f -l logs/comp.log || { echo "COMPILE FAILED"; exit 1; }

# 3. run each seed into its own test name inside simv.vdb
for s in $(seq 1 $N_SEEDS); do
  ./simv +UVM_TESTNAME=apb_rand_test +ntb_random_seed=$s \
         -cm $CM -cm_name seed$s -l logs/seed$s.log > /dev/null
  res=$(grep -E "UVM_ERROR :|UVM_FATAL :" logs/seed$s.log | tr -s ' ' | tr '\n' ' ')
  cov=$(grep "\[COV\] total" logs/seed$s.log | sed 's/.*total=/total=/' | cut -d' ' -f1)
  echo "seed$s  $res $cov"
done

# 4. merge all seeds and generate html report
urg -dir simv.vdb -report urgReport -log logs/urg.log
echo "report: urgReport/dashboard.html  urgReport/groups.html"
