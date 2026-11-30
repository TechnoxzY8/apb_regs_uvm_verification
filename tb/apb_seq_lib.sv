class apb_rand_seq extends uvm_sequence #(apb_tr);
  `uvm_object_utils(apb_rand_seq)
  int n = 20;                               // number of random transfers
  function new(string name = "apb_rand_seq");
    super.new(name);
  endfunction
  task body();
    void'($value$plusargs("N=%d", n));      // ./simv +N=200 to change count
    repeat (n) begin
      apb_tr tr = apb_tr::type_id::create("tr");
      start_item(tr);
      if (!tr.randomize()) `uvm_error("RAND", "randomize failed")
      finish_item(tr);
    end
  endtask
endclass
