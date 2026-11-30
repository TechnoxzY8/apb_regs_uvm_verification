interface apb_if(input logic pclk);
  logic        presetn;
  logic        psel, penable, pwrite;
  logic [7:0]  paddr;
  logic [31:0] pwdata, prdata;
  logic        pready, pslverr;

  // driver view: drive 1ns after posedge, sample just before posedge
  clocking drv_cb @(posedge pclk);
    default input #1step output #1;
    output psel, penable, pwrite, paddr, pwdata;
    input  prdata, pready, pslverr;
  endclocking

  // monitor view: sample only, drives nothing
  clocking mon_cb @(posedge pclk);
    default input #1step;
    input psel, penable, pwrite, paddr, pwdata, prdata, pready, pslverr;
  endclocking

  modport drv_mp (clocking drv_cb, input presetn);
  modport mon_mp (clocking mon_cb, input presetn);
endinterface
