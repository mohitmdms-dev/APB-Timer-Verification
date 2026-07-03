class apb_base_test extends uvm_test;

    `uvm_component_utils(apb_base_test)

    // Environment handle
    apb_env env;

    // Constructor

    function new(string name = "apb_base_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    // Build Phase

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        
        // Create the environment
        env = apb_env::type_id::create("env", this);
        
        // Note: The virtual interface was passed to "uvm_test_top" from tb_top.
        // We do not need to manually pass it down here; the Driver and Monitor 
        // will fetch it directly from the config_db using empty context paths.
    endfunction

    // End of Elaboration Phase (Great for debugging topology)

    function void end_of_elaboration_phase(uvm_phase phase);
        super.end_of_elaboration_phase(phase);
        // Prints the entire UVM component hierarchy to the log
        uvm_top.print_topology();
    endfunction

endclass