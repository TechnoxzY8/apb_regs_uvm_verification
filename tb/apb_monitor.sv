class apb_monitor extends uvm_monitor;
  `uvm_component_utils(apb_monitor)
  virtual apb_if vif;
  uvm_analysis_port #(apb_tr) ap;
  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    ap = new("ap", this);
    if (!uvm_config_db#(virtual apb_if)::get(this, "", "vif", vif))
      `uvm_fatal("NOVIF", "vif not set for monitor")
  endfunction
  task run_phase(uvm_phase phase);
    apb_tr       tr;
    int unsigned idle_cnt, wait_cnt;        // counted since last completion
    forever begin
      @(vif.mon_cb);
      if (vif.mon_cb.psel && vif.mon_cb.penable) begin    // ACCESS
        if (vif.mon_cb.pready) begin
          tr = apb_tr::type_id::create("tr");   // completion cycle
          tr.write = vif.mon_cb.pwrite;
          tr.addr  = vif.mon_cb.paddr;
          tr.data  = vif.mon_cb.pwrite ? vif.mon_cb.pwdata : vif.mon_cb.prdata;
          tr.err   = vif.mon_cb.pslverr;
          tr.gap   = (idle_cnt > 3) ? 3 : idle_cnt;     // observed, saturate at 3
          tr.waits = wait_cnt;
          ap.write(tr);
          idle_cnt = 0;
          wait_cnt = 0;
        end else
          wait_cnt++;                       // wait state
      end else if (vif.mon_cb.psel === 0)
        idle_cnt++;                         // IDLE (X during reset not counted)
    end
  endtask
endclass
