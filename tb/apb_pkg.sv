// all UVM classes, compiled as one package (order = dependency order)
`include "uvm_macros.svh"
package apb_pkg;
  import uvm_pkg::*;

  // agent
  `include "apb_tr.sv"
  typedef uvm_sequencer #(apb_tr) apb_sequencer;
  `include "apb_seq_lib.sv"
  `include "apb_driver.sv"
  `include "apb_monitor.sv"
  `include "apb_agent.sv"

  // register model
  `include "apb_reg_model.sv"
  `include "apb_adapter.sv"

  // env
  `include "apb_scoreboard.sv"
  `include "apb_cov.sv"
  `include "apb_env.sv"

  // sequences + tests
  `include "apb_ral_seq.sv"
  `include "apb_tests.sv"
endpackage
