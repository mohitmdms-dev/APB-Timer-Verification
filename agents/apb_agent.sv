class apb_agent extends uvm_agent;

    `uvm_component_utils(apb_agent)


    //agent components
    apb_driver driver;
    apb_monitor monitor;
    apb_sequencer sequencer;

    //analysis port to expose the monitor's port to the env level
    uvm_analysis_port #(apb_seq_item) ap;

    //constructor
    function new(string name = "apb_agent", uvm_component parent = null);
        super.new(name, parent);
    endfunction

//build phase

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        //create the analysis port
        ap = new("ap", this);

        //monitor is always built
        monitor = apb_monitor::type_id::create("monitor", this);


        //only build the driver and sequencer if the agent is active
        if(get_is_active() == UVM_ACTIVE) begin
            driver = apb_driver::type_id::create("driver", this);
            sequencer = apb_sequencer::type_id::create("sequencer", this);
        end
    endfunction

//connect phase

function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);

    // Expose the monitor's analysis port up to the agent boundary
    monitor.ap.connect(this.ap);

    //connect the driver to the sequencer
    if(get_is_active() == UVM_ACTIVE) begin
        driver.seq_item_port.connect(sequencer.seq_item_export);
    end
endfunction

endclass
