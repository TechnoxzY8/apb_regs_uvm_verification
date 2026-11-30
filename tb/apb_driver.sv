class apb_driver extends uvm_driver #(apb_tr);
  `uvm_component_utils(apb_driver)
  virtual apb_if vif;
  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual apb_if)::get(this, "", "vif", vif))
      `uvm_fatal("NOVIF", "vif not set for driver")
  endfunction
  task run_phase(uvm_phase phase);
    go_idle();                              // takes effect at first edge + 1ns
    vif.drv_cb.pwrite  <= 0;
    vif.drv_cb.paddr   <= 0;
    vif.drv_cb.pwdata  <= 0;
    wait (vif.presetn === 1);               // presetn not in cb, read directly
    forever begin
      if (req == null) seq_item_port.get_next_item(req);  // bus IDLE: wait for item
      repeat (req.gap == 0 ? 1 : req.gap) @(vif.drv_cb);  // IDLE cycles before SETUP
      drive_one(req);
      seq_item_port.item_done();
      seq_item_port.try_next_item(req);     // next item already waiting?
      while (req != null && req.gap == 0) begin           // back-to-back: no IDLE
        drive_one(req);
        seq_item_port.item_done();
        seq_item_port.try_next_item(req);
      end
      go_idle();                            // req may hold an item with gap > 0
    end
  endtask
  task go_idle();
    vif.drv_cb.psel    <= 0;
    vif.drv_cb.penable <= 0;
  endtask
  task drive_one(apb_tr tr);                // called right after a clock edge
    vif.drv_cb.psel    <= 1;                // SETUP
    vif.drv_cb.penable <= 0;
    vif.drv_cb.pwrite  <= tr.write;
    vif.drv_cb.paddr   <= tr.addr;
    if (tr.write) vif.drv_cb.pwdata <= tr.data;
    @(vif.drv_cb);                          // ACCESS
    vif.drv_cb.penable <= 1;
    @(vif.drv_cb);
    while (!vif.drv_cb.pready) @(vif.drv_cb);   // wait state
    if (!tr.write) tr.data = vif.drv_cb.prdata; // value sampled just before edge
    tr.err = vif.drv_cb.pslverr;
  endtask                                   // returns at completion edge, psel still 1
endclass
