class irq_test extends apb_base_test;

    `uvm_component_utils(irq_test)

    function new(string name = "irq_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
        apb_irq_seq seq = apb_irq_seq::type_id::create("seq");
        
        phase.raise_objection(this);
        seq.start(env.agent.sequencer); 
        phase.drop_objection(this);
    endtask

endclass