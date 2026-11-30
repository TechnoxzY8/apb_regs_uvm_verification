// ---------------- tests ----------------
class apb_base_test extends uvm_test;       // builds env only
  `uvm_component_utils(apb_base_test)
  apb_env env;
  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction
  function void build_phase(uvm_phase phase);
    env = apb_env::type_id::create("env", this);
  endfunction
endclass

class ral_test extends apb_base_test;       // register-level directed test
  `uvm_component_utils(ral_test)
  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction
  task run_phase(uvm_phase phase);
    ral_seq seq = ral_seq::type_id::create("seq");
    seq.regm = env.regm;
    phase.raise_objection(this);
    seq.start(null);                        // map already knows which sqr to use
    #20;
    phase.drop_objection(this);
  endtask
endclass

class apb_rand_test extends apb_base_test;  // bus-level random test
  `uvm_component_utils(apb_rand_test)
  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction
  task run_phase(uvm_phase phase);
    apb_rand_seq seq = apb_rand_seq::type_id::create("seq");
    phase.raise_objection(this);
    seq.start(env.agt.sqr);
    #20;
    phase.drop_objection(this);
  endtask
endclass

// agent PASSIVE: tb_top's ext_master drives the bus, env only watches.
// scb + predictor + cov still work: mirror follows traffic it did not start.
class apb_passive_test extends apb_base_test;
  `uvm_component_utils(apb_passive_test)
  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction
  function void build_phase(uvm_phase phase);
    uvm_config_db#(uvm_active_passive_enum)::set(this, "env.agt", "is_active", UVM_PASSIVE);
    super.build_phase(phase);
  endfunction
  function void end_of_elaboration_phase(uvm_phase phase);
    uvm_top.print_topology();               // agt should have mon only
  endfunction
  task run_phase(uvm_phase phase);
    uvm_event start_ev = uvm_event_pool::get_global("ext_start");
    uvm_event done_ev  = uvm_event_pool::get_global("ext_done");
    phase.raise_objection(this);
    start_ev.trigger();                     // tell tb_top's ext_master to go
    done_ev.wait_trigger();                 // its last transfer finished
    #20;
    phase.drop_objection(this);
  endtask
endclass
