class reset_test extends apb_base_test;

    `uvm_component_utils(reset_test)

    function new(string name = "reset_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
        apb_reset_seq seq = apb_reset_seq::type_id::create("seq");
        run_seq(phase, seq);
    endtask

endclass
