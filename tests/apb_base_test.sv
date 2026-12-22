class apb_base_test extends uvm_test;

    `uvm_component_utils(apb_base_test)

    apb_env env;

    function new(string name = "apb_base_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        env = apb_env::type_id::create("env", this);
    endfunction

    function void end_of_elaboration_phase(uvm_phase phase);
        uvm_root::get().print_topology();
    endfunction

    //run a sequence
    task run_seq(uvm_phase phase, uvm_sequence_base seq);
        phase.raise_objection(this);
        seq.start(env.agent.sequencer);
        #100ns;
        phase.drop_objection(this);
    endtask

endclass
