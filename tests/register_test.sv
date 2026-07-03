class register_test extends apb_base_test;

    `uvm_component_utils(register_test)

    function new(string name = "register_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
        apb_base_seq seq = apb_base_seq::type_id::create("seq");
        bit [31:0] read_val;
        bit [31:0] test_val = 32'hDEAD_BEEF;

        phase.raise_objection(this);
        
        // Start the base sequence purely to gain access to the write_reg/read_reg API
        seq.start(env.agent.sequencer); 
        
        `uvm_info("REG_TEST", "Executing basic register read/write sanity check", UVM_LOW)
        
        // Write to SCRATCH_REG (0x1C)
        seq.write_reg(32'h1C, test_val);
        
        // Read it back
        seq.read_reg(32'h1C, read_val);
        
        if (read_val !== test_val) begin
            `uvm_error("REG_TEST", $sformatf("Mismatch! Wrote: 0x%0h, Read: 0x%0h", test_val, read_val))
        end else begin
            `uvm_info("REG_TEST", "Register sanity check PASSED", UVM_LOW)
        end

        phase.drop_objection(this);
    endtask

endclass