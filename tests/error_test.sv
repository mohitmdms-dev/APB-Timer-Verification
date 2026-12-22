class error_test extends apb_base_test;

    `uvm_component_utils(error_test)

    function new(string name = "error_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
        apb_error_seq seq = apb_error_seq::type_id::create("seq");
        run_seq(phase, seq);
    endtask

endclass
