class ral_seq extends uvm_reg_sequence;
  `uvm_object_utils(ral_seq)
  apb_reg_block regm;                       // set by test before start
  function new(string name = "ral_seq");
    super.new(name);
  endfunction
  task body();
    uvm_status_e   status;
    uvm_reg_data_t v;

    regm.ctrl.write(status, 32'h5, .parent(this));            // en=1 mode=2
    `uvm_info("RAL", $sformatf("1 write ctrl=5         %s", status.name()), UVM_LOW)

    regm.data0.write(status, 32'hA5, .parent(this));
    `uvm_info("RAL", $sformatf("2 write data0=a5       %s", status.name()), UVM_LOW)

    regm.data0.mirror(status, UVM_CHECK, .parent(this));      // read + compare
    `uvm_info("RAL", $sformatf("3 mirror data0         %s", status.name()), UVM_LOW)

    regm.id.read(status, v, .parent(this));
    `uvm_info("RAL", $sformatf("4 read id=%08h    %s", v, status.name()), UVM_LOW)

    regm.id.write(status, 32'hFFFF_FFFF, .parent(this));      // RO -> pslverr
    `uvm_info("RAL", $sformatf("5 write id (RO)        %s", status.name()), UVM_LOW)

    regm.data1.poke(status, 32'h1234_5678, .parent(this));    // back-door, 0 time
    `uvm_info("RAL", $sformatf("6 poke data1=12345678  %s", status.name()), UVM_LOW)

    regm.data1.mirror(status, UVM_CHECK, .parent(this));      // front-door check
    `uvm_info("RAL", $sformatf("7 mirror data1         %s", status.name()), UVM_LOW)

    regm.data0.peek(status, v, .parent(this));                // back-door read
    `uvm_info("RAL", $sformatf("8 peek data0=%08h %s", v, status.name()), UVM_LOW)

    regm.mirror(status, UVM_CHECK, .parent(this));            // all 4 regs
    `uvm_info("RAL", $sformatf("9 mirror all regs      %s", status.name()), UVM_LOW)

    `uvm_info("RAL", $sformatf("10 mirrored ctrl.en=%0d ctrl.mode=%0d",
              regm.ctrl.en.get_mirrored_value(),
              regm.ctrl.mode.get_mirrored_value()), UVM_LOW)
  endtask
endclass
