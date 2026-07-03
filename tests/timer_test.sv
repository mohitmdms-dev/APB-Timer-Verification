class timer_test extends apb_base_test;
    `uvm_component_utils(timer_test)

    function new(string name = "timer_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
        apb_base_seq seq = apb_base_seq::type_id::create("seq");
        
        phase.raise_objection(this);
        
        // Tell the sequence which sequencer to run on
        seq.start(env.agent.sequencer); 
        
        // Using our high-level API to configure the timer
        seq.write_reg(32'h08, 32'd100); // PERIOD = 100
        seq.write_reg(32'h0C, 32'd50);  // COMPARE = 50
        seq.write_reg(32'h00, 32'd1);   // ENABLE = 1 (MODE_ONESHOT)
        
        #2000ns; // Wait for hardware to process
        
        phase.drop_objection(this);
    endtask
endclass