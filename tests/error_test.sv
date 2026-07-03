class error_test extends apb_base_test;

    `uvm_component_utils(error_test)

    function new(string name = "error_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
        apb_error_seq seq = apb_error_seq::type_id::create("seq");
        
        // Raise objection to prevent simulation from ending prematurely
        phase.raise_objection(this);
        
        // Execute the sequence
        seq.start(env.agent.sequencer); 
        
        // Drop objection to allow simulation to terminate
        phase.drop_objection(this);
    endtask

endclass