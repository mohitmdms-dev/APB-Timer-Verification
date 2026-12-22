class apb_driver extends uvm_driver #(apb_seq_item);

    `uvm_component_utils(apb_driver)

    virtual apb_if vif;

    function new(string name = "apb_driver", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db#(virtual apb_if)::get(this, "", "vif", vif))
            `uvm_fatal("NO_VIF", {"virtual interface must be set for: ", get_full_name(), ".vif"})
    endfunction

    task run_phase(uvm_phase phase);
        reset_bus();
        wait (vif.PRESETn === 1'b1);
        forever begin
            seq_item_port.get_next_item(req);
            drive_transfer(req);
            seq_item_port.item_done();
        end
    endtask

    //reset bus task
    task reset_bus();
        vif.PADDR   <= '0;
        vif.PPROT   <= '0;
        vif.PSEL    <= 1'b0;
        vif.PENABLE <= 1'b0;
        vif.PWRITE  <= 1'b0;
        vif.PWDATA  <= '0;
        vif.PSTRB   <= '0;
    endtask

    task drive_transfer(apb_seq_item txn);
        @(vif.master_cb);

        //SETUP PHASE
        vif.master_cb.PSEL    <= 1'b1;
        vif.master_cb.PENABLE <= 1'b0;
        vif.master_cb.PADDR   <= txn.addr;
        vif.master_cb.PPROT   <= txn.prot;
        vif.master_cb.PWRITE  <= txn.is_write;
        vif.master_cb.PWDATA  <= txn.is_write ? txn.data : '0;
        vif.master_cb.PSTRB   <= txn.is_write ? txn.strb : '0;

        //ACCESS PHASE
        @(vif.master_cb);
        vif.master_cb.PENABLE <= 1'b1;

        //WAIT STATES
        @(vif.master_cb);
        while (vif.master_cb.PREADY !== 1'b1)
            @(vif.master_cb);

        //TRANSFER COMPLETION
        if (!txn.is_write)
            txn.data = vif.master_cb.PRDATA;
        txn.slverr = vif.master_cb.PSLVERR;

        //CLEANUP PHASE
        vif.master_cb.PSEL    <= 1'b0;
        vif.master_cb.PENABLE <= 1'b0;
    endtask

endclass
