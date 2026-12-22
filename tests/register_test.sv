class register_test extends apb_base_test;

    `uvm_component_utils(register_test)

    function new(string name = "register_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
        apb_reg_seq seq = apb_reg_seq::type_id::create("seq");
        run_seq(phase, seq);
    endtask

endclass
