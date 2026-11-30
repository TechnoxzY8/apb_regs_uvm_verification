// APB3 slave: 4 x 32-bit registers
//   0x00 ctrl  RW
//   0x04 data0 RW
//   0x08 data1 RW
//   0x0C id    RO (write -> PSLVERR)
//   >0x0C      invalid (-> PSLVERR)
// default: no wait state; +define+WAIT_STATES -> 0~3 wait cycles per transfer
module apb_regs (
  input  logic        pclk,
  input  logic        presetn,
  input  logic        psel,
  input  logic        penable,
  input  logic        pwrite,
  input  logic [7:0]  paddr,
  input  logic [31:0] pwdata,
  output logic [31:0] prdata,
  output logic        pready,
  output logic        pslverr
);
  localparam logic [31:0] ID = 32'h5A5A_0001;
  logic [31:0] ctrl, data0, data1;

  wire setup  = psel && !penable;                             // SETUP phase
  wire access = psel &&  penable;                             // ACCESS phase
  wire bad    = (paddr > 8'h0C) || (pwrite && paddr == 8'h0C);

`ifdef WAIT_STATES
  logic [7:0] lfsr;                                           // pseudo-random source
  logic [1:0] wcnt;                                           // wait cycles left
  always @(posedge pclk or negedge presetn) begin
    if (!presetn) begin
      lfsr <= 8'h5A;
      wcnt <= 0;
    end else begin
      lfsr <= {lfsr[6:0], lfsr[7] ^ lfsr[5] ^ lfsr[4] ^ lfsr[3]};
      if (setup)                    wcnt <= lfsr[1:0];        // pick 0~3 waits
      else if (access && wcnt != 0) wcnt <= wcnt - 1;
    end
  end
  assign pready = !access || (wcnt == 0);                     // low only while waiting
`else
  assign pready = 1'b1;                                       // always ready
`endif

  wire done = access && pready;                               // completion cycle
  assign pslverr = done && bad;                               // valid only when done

  always @(posedge pclk or negedge presetn) begin
    if (!presetn) begin
      ctrl  <= 0;
      data0 <= 0;
      data1 <= 0;
    end else if (done && pwrite && !bad) begin                // write once, at completion
      case (paddr)
        8'h00: ctrl  <= pwdata;
`ifdef DUT_BUG
        8'h04: data0 <= pwdata + 1;                           // injected bug
`else
        8'h04: data0 <= pwdata;
`endif
        8'h08: data1 <= pwdata;
      endcase
    end
  end

  always @(*) begin                                           // read is combinational
    case (paddr)
      8'h00:   prdata = ctrl;
      8'h04:   prdata = data0;
      8'h08:   prdata = data1;
      8'h0C:   prdata = ID;
      default: prdata = 32'h0;
    endcase
  end
endmodule
