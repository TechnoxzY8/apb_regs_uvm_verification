// APB protocol checker: watches the bus only, drives nothing
module apb_checker (
  input logic        pclk, presetn,
  input logic        psel, penable, pwrite, pready, pslverr,
  input logic [7:0]  paddr,
  input logic [31:0] pwdata
);
  wire setup  = psel && !penable;
  wire access = psel &&  penable;

  // R1: SETUP lasts exactly one cycle, then ACCESS
  a_setup_to_access: assert property (@(posedge pclk) disable iff (!presetn)
    setup |=> access)
    else $error("R1 SETUP not followed by ACCESS");

  // R2: penable must not rise without a SETUP cycle before it
  a_no_skip_setup: assert property (@(posedge pclk) disable iff (!presetn)
    $rose(penable) |-> $past(setup))
    else $error("R2 PENABLE rose without SETUP");

  // R3: addr/ctrl/data stay stable from SETUP into ACCESS
  a_stable: assert property (@(posedge pclk) disable iff (!presetn)
    access |-> $stable(paddr) && $stable(pwrite) && $stable(pwdata))
    else $error("R3 signals changed in ACCESS");

  // R4: after completion, penable drops next cycle
  a_penable_drop: assert property (@(posedge pclk) disable iff (!presetn)
    (access && pready) |=> !penable)
    else $error("R4 PENABLE not dropped after transfer");

  // R5: pslverr only valid on completion cycle
  a_err_window: assert property (@(posedge pclk) disable iff (!presetn)
    pslverr |-> (access && pready))
    else $error("R5 PSLVERR outside ACCESS");

  // R6: during a wait state the master must stay in ACCESS
  a_hold_in_wait: assert property (@(posedge pclk) disable iff (!presetn)
    (access && !pready) |=> access)
    else $error("R6 left ACCESS while PREADY low");
endmodule
