// top: clock, reset, DUT + checker + interface, start UVM
// module name must stay "tb": RAL back-door path is "tb.u_dut"
`include "uvm_macros.svh"
module tb;
  import uvm_pkg::*;
  import apb_pkg::*;

  logic pclk = 0;
  always #5 pclk = ~pclk;

  apb_if vif(pclk);

  apb_regs u_dut(
    .pclk(pclk), .presetn(vif.presetn),
    .psel(vif.psel), .penable(vif.penable), .pwrite(vif.pwrite),
    .paddr(vif.paddr), .pwdata(vif.pwdata),
    .prdata(vif.prdata), .pready(vif.pready), .pslverr(vif.pslverr));

  apb_checker u_chk(
    .pclk(pclk), .presetn(vif.presetn),
    .psel(vif.psel), .penable(vif.penable), .pwrite(vif.pwrite),
    .pready(vif.pready), .pslverr(vif.pslverr),
    .paddr(vif.paddr), .pwdata(vif.pwdata));

  initial begin                             // reset: same timing as apb_test1
    vif.presetn = 0;
    repeat (2) @(posedge pclk);
    vif.presetn <= 1;
  end

  // ---- ext_master: plain SV master, stands in for "another bus master" ----
  // idle unless apb_passive_test triggers "ext_start"; same 5 transfers as apb_test1
  task automatic ext_xfer(bit wr, bit [7:0] a, bit [31:0] d = 0);
    @(posedge pclk);                        // SETUP
    vif.psel <= 1;  vif.penable <= 0;
    vif.pwrite <= wr;  vif.paddr <= a;
    if (wr) vif.pwdata <= d;
    @(posedge pclk);                        // ACCESS
    vif.penable <= 1;
    @(posedge pclk);
    while (!vif.pready) @(posedge pclk);    // wait state
    vif.psel <= 0;  vif.penable <= 0;       // back to IDLE
  endtask

  initial begin : ext_master
    uvm_event start_ev, done_ev;
    start_ev = uvm_event_pool::get_global("ext_start");   // assign here, not in the
    done_ev  = uvm_event_pool::get_global("ext_done");    // declaration (static init)
    start_ev.wait_ptrigger();               // never fires in active tests
    vif.psel = 0;  vif.penable = 0;  vif.pwrite = 0;  vif.paddr = 0;  vif.pwdata = 0;
    wait (vif.presetn === 1);
    ext_xfer(1, 8'h04, 32'h0000_00a5);      // write data0
    ext_xfer(0, 8'h04);                     // read data0     -> a5
    ext_xfer(0, 8'h0C);                     // read id        -> 5a5a0001
    ext_xfer(1, 8'h0C, 32'hdead_beef);      // write RO id    -> PSLVERR
    ext_xfer(0, 8'h20);                     // illegal addr   -> PSLVERR
    done_ev.trigger();
  end

  initial begin
    $fsdbDumpfile("wave.fsdb");
    $fsdbDumpvars(0, tb);
    uvm_config_db#(virtual apb_if)::set(null, "uvm_test_top.env.agt.*", "vif", vif);
    run_test("ral_test");
  end
endmodule
