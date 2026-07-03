class apb_driver extends uvm_driver #(apb_seq_item);

    `uvm_component_utils(apb_driver)

    virtual apb_if vif;

    function new(string name = "apb_driver", uvm_component parent = null);
        super.new(name, parent);
    endfunction


//Build phase

function void build_phase(uvm_phase phase);
    super.build_phase(phase);
        if(!uvm_config_db#(virtual apb_if)::get(this, "", "vif", vif)) begin
            `uvm_fatal("NO_VIF", "virtual interface must be set for: " + get_full_name() + ".vif");
        end
endfunction


//Run phase

task run_phase(uvm_phase phase);
    
    //initialize bus to a safe idle state
    reset_bus();

    forever begin
        // wait for system reset to be deasserted
        wait(vif.PRESETn ==1'b1);

        //get the next sequence item from the sequencer
        seq_item_port.get_next_item(req);

        //drive the transaction on the bus
        drive_transaction(req);

        //inform the sequencer that the item has been processed
        seq_item_port.item_done();
    end
endtask


//reset bus task

task reset_bus();
    vif.PADDR <= '0;
    vif.PPROT <= '0;
    vif.PSEL <= 1'b0;
    vif.PENABLE <= 1'b0;
    vif.PWRITE <= 1'b0;
    vif.PWDATA <= '0;
    vif.PSTRB <= '0;
endtask


//drive transfer task

task drive_transfer(apb_seq_item txn);
    
    //wait for next active clock edge
    @(vif.master_cb);

//SETUP PHASE
    vif.master_cb.PSEL <= 1'b1;
    vif.master_cb.PENABLE <= 1'b0;
    vif.master_cb.PADDR <= txn.addr;
    vif.master_cb.PPROT <= txn.prot;
    vif.master_cb.PWRITE <= txn.write;

    if(txn.is_write) begin
        vif.master_cb.PWDATA <= txn.data;
        vif.master_cb.PSTRB <= txn.strb;
    end
    else begin
        vif.master_cb.PWDATA <= '0; //Clean logs during reads
        vif.master_cb.PSTRB <= '0;
    end

    //wait one clock cycle for the setup phase to complete
    @(vif.master_cb);

//ACCESS PHASE
    vif.master_cb.PENABLE <= 1'b1;

    //wait one clock cycle to sample the dut response
    @(vif.master_cb);

//WAIT STATE EVALUTION
    //loop as long as PREADY is low, indicating the slave is not ready to complete the transfer
    while(vif.master_cb.PREADY !== 1'b1) begin
        //wait for the next clock edge to sample the dut response
        @(vif.master_cb);
    end

//TRANSFER COMPLETION
    
    if(!txn.is_write) begin
        txn.data = vif.master_cb.PRDATA;
    end
    txn.slverr = vif.master_cb.PSLVERR;

//CLEANUP PHASE
    // Deassert control signals. If back-to-back transfers occur, 
    // the next call to drive_transfer will immediately assert PSEL
    vif.master_cb.PSEL <= 1'b0;
    vif.master_cb.PENABLE <= 1'b0;
endtask

endclass

       


