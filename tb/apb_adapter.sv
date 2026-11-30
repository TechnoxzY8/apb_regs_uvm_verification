// ---------------- adapter: reg op <-> apb_tr ----------------
class apb_adapter extends uvm_reg_adapter;
  `uvm_object_utils(apb_adapter)
  function new(string name = "apb_adapter");
    super.new(name);
    supports_byte_enable = 0;
    provides_responses   = 0;               // driver writes rdata into same tr
  endfunction
  virtual function uvm_sequence_item reg2bus(const ref uvm_reg_bus_op rw);
    apb_tr tr = apb_tr::type_id::create("tr");
    tr.write = (rw.kind == UVM_WRITE);
    tr.addr  = rw.addr[7:0];
    tr.data  = rw.data[31:0];
    return tr;
  endfunction
  virtual function void bus2reg(uvm_sequence_item bus_item, ref uvm_reg_bus_op rw);
    apb_tr tr;
    if (!$cast(tr, bus_item)) begin
      `uvm_fatal("ADAPT", "bus_item is not apb_tr")
      return;
    end
    rw.kind   = tr.write ? UVM_WRITE : UVM_READ;
    rw.addr   = tr.addr;
    rw.data   = tr.data;
    rw.status = tr.err ? UVM_NOT_OK : UVM_IS_OK;   // pslverr -> NOT_OK
  endfunction
endclass
