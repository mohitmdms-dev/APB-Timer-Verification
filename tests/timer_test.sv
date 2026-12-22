class timer_test extends apb_base_test;

    `uvm_component_utils(timer_test)

    function new(string name = "timer_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
        apb_timer_seq seq = apb_timer_seq::type_id::create("seq");
        run_seq(phase, seq);
    endtask

endclass
