class reset_test extends apb_base_test;

    `uvm_component_utils(reset_test)

    function new(string name = "reset_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
        apb_base_seq seq = apb_base_seq::type_id::create("seq");
        
        phase.raise_objection(this);
        seq.start(env.agent.sequencer); 
        
        `uvm_info("RST_TEST", "Starting the timer", UVM_LOW)
        seq.write_reg(32'h08, 32'd500); // PERIOD = 500
        seq.write_reg(32'h00, 32'd1);   // ENABLE = 1
        
        // Wait a short time to let the counter climb
        #150ns;
        
        `uvm_info("RST_TEST", "Asserting SOFT_RST mid-flight", UVM_LOW)
        // Bit 0 = ENABLE, Bit 3 = SOFT_RST. Binary 1001 = 0x9
        seq.write_reg(32'h00, 32'h9); 
        
        // Wait to ensure the scoreboard didn't flag any mismatch errors
        #100ns;
        
        `uvm_info("RST_TEST", "Soft reset test complete", UVM_LOW)

        phase.drop_objection(this);
    endtask

endclass