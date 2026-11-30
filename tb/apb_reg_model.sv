// ---------------- register model ----------------
// ctrl: 3 fields, to show reg -> field structure
class reg_ctrl extends uvm_reg;
  `uvm_object_utils(reg_ctrl)
  rand uvm_reg_field en;                    // bit 0
  rand uvm_reg_field mode;                  // bits 2:1
  rand uvm_reg_field rsvd;                  // bits 31:3
  function new(string name = "reg_ctrl");
    super.new(name, 32, UVM_NO_COVERAGE);
  endfunction
  virtual function void build();
    en   = uvm_reg_field::type_id::create("en");
    mode = uvm_reg_field::type_id::create("mode");
    rsvd = uvm_reg_field::type_id::create("rsvd");
    //             parent size lsb access volatile reset has_rst rand indiv
    en.configure  (this,  1,   0, "RW", 0,       0,    1,      1,   0);
    mode.configure(this,  2,   1, "RW", 0,       0,    1,      1,   0);
    rsvd.configure(this, 29,   3, "RW", 0,       0,    1,      1,   0);
  endfunction
endclass

// data0 / data1: one 32-bit RW field
class reg_data extends uvm_reg;
  `uvm_object_utils(reg_data)
  rand uvm_reg_field val;
  function new(string name = "reg_data");
    super.new(name, 32, UVM_NO_COVERAGE);
  endfunction
  virtual function void build();
    val = uvm_reg_field::type_id::create("val");
    val.configure(this, 32, 0, "RW", 0, 0, 1, 1, 0);
  endfunction
endclass

// id: read-only, reset value = DUT localparam
class reg_id extends uvm_reg;
  `uvm_object_utils(reg_id)
  uvm_reg_field val;
  function new(string name = "reg_id");
    super.new(name, 32, UVM_NO_COVERAGE);
  endfunction
  virtual function void build();
    val = uvm_reg_field::type_id::create("val");
    val.configure(this, 32, 0, "RO", 0, 32'h5A5A_0001, 1, 0, 0);
  endfunction
endclass

class apb_reg_block extends uvm_reg_block;
  `uvm_object_utils(apb_reg_block)
  rand reg_ctrl ctrl;
  rand reg_data data0, data1;
  reg_id        id;
  function new(string name = "apb_reg_block");
    super.new(name, UVM_NO_COVERAGE);
  endfunction
  virtual function void build();
    //                        name           base n_bytes endian
    default_map = create_map("default_map", 0,   4,      UVM_LITTLE_ENDIAN);

    ctrl = reg_ctrl::type_id::create("ctrl");
    ctrl.configure(this, null, "ctrl");     // 3rd arg: HDL name in DUT (back-door)
    ctrl.build();
    default_map.add_reg(ctrl, 'h00, "RW");

    data0 = reg_data::type_id::create("data0");
    data0.configure(this, null, "data0");
    data0.build();
    default_map.add_reg(data0, 'h04, "RW");

    data1 = reg_data::type_id::create("data1");
    data1.configure(this, null, "data1");
    data1.build();
    default_map.add_reg(data1, 'h08, "RW");

    id = reg_id::type_id::create("id");
    id.configure(this, null, "");           // localparam: no back-door path
    id.build();
    default_map.add_reg(id, 'h0C, "RO");
  endfunction
endclass
