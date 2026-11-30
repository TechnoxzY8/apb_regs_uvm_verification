// ---------------- env ----------------
//   mon.ap -> scb (check vs mirror) -> predictor (update mirror)
//   mon.ap -> cov (functional coverage)
class apb_env extends uvm_env;
  `uvm_component_utils(apb_env)
  apb_agent                   agt;
  apb_reg_block               regm;
  apb_adapter                 adapter;
  uvm_reg_predictor #(apb_tr) predictor;
  apb_scoreboard              scb;
  apb_cov                     cov;
  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction
  function void build_phase(uvm_phase phase);
    agt = apb_agent::type_id::create("agt", this);
    regm = apb_reg_block::type_id::create("regm");
    regm.configure(null, "tb.u_dut");       // HDL root for back-door
    regm.build();
    regm.lock_model();
    regm.reset();                           // mirrored value = reset value
    adapter   = apb_adapter::type_id::create("adapter");
    predictor = uvm_reg_predictor#(apb_tr)::type_id::create("predictor", this);
    scb = apb_scoreboard::type_id::create("scb", this);
    scb.regm = regm;
    cov = apb_cov::type_id::create("cov", this);
  endfunction
  function void connect_phase(uvm_phase phase);
    if (agt.get_is_active() == UVM_ACTIVE)             // passive: no sqr, no front-door
      regm.default_map.set_sequencer(agt.sqr, adapter);  // front-door path
    regm.default_map.set_auto_predict(0);              // use explicit predictor
    predictor.map     = regm.default_map;
    predictor.adapter = adapter;
    agt.mon.ap.connect(scb.imp);                       // 1. check
    scb.ap.connect(predictor.bus_in);                  // 2. then update mirror
    agt.mon.ap.connect(cov.analysis_export);           // coverage
  endfunction
endclass
