// functional coverage: listens to monitor, like scoreboard but only counts
class apb_cov extends uvm_subscriber #(apb_tr);   // has built-in analysis_export
  `uvm_component_utils(apb_cov)
  apb_tr tr;                                // current transfer, used by cg
  bit    raw;                               // 1 = read hits an addr written before
  bit    written [bit [7:0]];               // addr -> written ok at least once

  covergroup cg;
    option.per_instance = 1;
    cp_addr: coverpoint tr.addr {
      bins ctrl    = {8'h00};
      bins data0   = {8'h04};
      bins data1   = {8'h08};
      bins id      = {8'h0C};
      bins invalid = {[8'h10:8'hFF]};
    }
    cp_dir: coverpoint tr.write {
      bins rd = {0};
      bins wr = {1};
    }
    cp_err: coverpoint tr.err {
      bins ok  = {0};
      bins err = {1};
    }
    x_addr_dir: cross cp_addr, cp_dir;      // 5 x 2 = 10 bins
    cp_raw: coverpoint raw iff (!tr.write) {  // write -> read same addr
      bins hit = {1};
    }
    cp_wdata: coverpoint tr.data iff (tr.write) {  // corner values on write
      bins zero  = {32'h0};
      bins ones  = {32'hFFFF_FFFF};
      bins other = {[32'h1:32'hFFFF_FFFE]};
    }
    cp_gap: coverpoint tr.gap {             // IDLE cycles before transfer (monitor)
      bins b2b  = {0};
      bins one  = {1};
      bins more = {[2:3]};
    }
    cp_waits: coverpoint tr.waits {         // PREADY-low cycles (needs WAIT_STATES)
      bins w0   = {0};
      bins w1   = {1};
      bins w2_3 = {[2:3]};
    }
    x_dir_waits: cross cp_dir, cp_waits;    // read and write both see waits
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    cg = new();
  endfunction

  function void write(apb_tr t);            // called by monitor ap.write
    tr  = t;
    raw = !t.write && written.exists(t.addr);
    cg.sample();
    if (t.write && !t.err) written[t.addr] = 1;
  endfunction

  function void report_phase(uvm_phase phase);
    `uvm_info("COV", $sformatf({"total=%.1f%%  addr=%.1f dir=%.1f err=%.1f cross=%.1f raw=%.1f wdata=%.1f",
              " gap=%.1f waits=%.1f dir_waits=%.1f"},
              cg.get_inst_coverage(),
              cg.cp_addr.get_inst_coverage(), cg.cp_dir.get_inst_coverage(),
              cg.cp_err.get_inst_coverage(), cg.x_addr_dir.get_inst_coverage(),
              cg.cp_raw.get_inst_coverage(), cg.cp_wdata.get_inst_coverage(),
              cg.cp_gap.get_inst_coverage(), cg.cp_waits.get_inst_coverage(),
              cg.x_dir_waits.get_inst_coverage()), UVM_LOW)
  endfunction
endclass
