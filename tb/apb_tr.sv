class apb_tr extends uvm_sequence_item;
  `uvm_object_utils(apb_tr)
  rand bit        write;                    // 1 = write, 0 = read
  rand bit [7:0]  addr;
  rand bit [31:0] data;                     // wdata for write, rdata for read
  rand bit [1:0]  gap;                      // IDLE cycles before this transfer, 0 = back-to-back
  bit             err;                      // filled by driver from pslverr
  int unsigned    waits;                    // filled by monitor: PREADY-low cycles
  constraint c_addr {
    addr dist { 8'h00 := 2, 8'h04 := 2, 8'h08 := 2, 8'h0C := 2,   // legal
                8'h10 := 1, 8'h20 := 1 };                         // invalid
  }
  constraint c_gap {
    gap dist { 0 := 2, 1 := 1, [2:3] := 1 };   // half of the transfers back-to-back
  }
`ifdef FIX_DATA
  constraint c_data {                       // fill the corner-value hole
    data dist { 32'h0 := 1, 32'hFFFF_FFFF := 1, [32'h1:32'hFFFF_FFFE] :/ 8 };   // :/ splits 8 over range
  }
`endif
  function new(string name = "apb_tr");
    super.new(name);
    gap = 1;                                // not randomized (e.g. from RAL adapter): one IDLE
  endfunction
  function string convert2string();
    return $sformatf("%s addr=%02h data=%08h err=%0b gap=%0d waits=%0d",
                     write ? "WRITE" : "READ ", addr, data, err, gap, waits);
  endfunction
endclass
