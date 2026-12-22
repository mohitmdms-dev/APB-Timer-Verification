class random_test extends apb_base_test;

    `uvm_component_utils(random_test)

    function new(string name = "random_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
        apb_random_seq seq = apb_random_seq::type_id::create("seq");
        if (!seq.randomize())
            `uvm_fatal("RAND", "Could not randomize sequence")
        run_seq(phase, seq);
    endtask

endclass
