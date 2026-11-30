// ---------------- scoreboard: reg model is the reference ----------------
// check each transfer against the mirror FIRST, then forward it to predictor
class apb_scoreboard extends uvm_scoreboard;
  `uvm_component_utils(apb_scoreboard)
  uvm_analysis_imp  #(apb_tr, apb_scoreboard) imp;   // from monitor
  uvm_analysis_port #(apb_tr) ap;                    // to predictor, after check
  apb_reg_block regm;                                // set by env
  int pass_cnt, fail_cnt;
  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction
  function void build_phase(uvm_phase phase);
    imp = new("imp", this);
    ap  = new("ap", this);
  endfunction
  function void write(apb_tr tr);
    uvm_reg        rg      = regm.default_map.get_reg_by_offset(tr.addr);
    bit            exp_err = (rg == null) || (tr.write && rg.get_rights() == "RO");
    bit            ok      = (tr.err == exp_err);
    uvm_reg_data_t exp     = 0;
    if (!tr.write && !exp_err) begin
      exp = rg.get_mirrored_value();        // mirror not yet updated by this read
      ok  = ok && (tr.data == exp);
    end
    if (ok) begin
      pass_cnt++;
      `uvm_info("SCB", {"PASS ", tr.convert2string()}, UVM_LOW)
    end else begin
      fail_cnt++;
      `uvm_error("SCB", $sformatf("FAIL %s  exp_err=%0b exp_data=%08h",
                 tr.convert2string(), exp_err, exp))
    end
    ap.write(tr);                           // now predictor updates the mirror
  endfunction
  function void report_phase(uvm_phase phase);
    `uvm_info("SCB", $sformatf("pass=%0d fail=%0d", pass_cnt, fail_cnt), UVM_LOW)
  endfunction
endclass
