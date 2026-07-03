class apb_monitor extends uvm_monitor;

    `uvm_component_utils(apb_monitor)

    virtual apb_if vif;
    uvm_analysis_port #(apb_seq_item) ap;

    //transcation object used for sampling
    apb_seq_item txn;

    //constructor
    function new(string name = "apb_monitor", uvm_component parent = null);
        super.new(name, parent);
    endfunction


//BUILD PHASE

    function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    ap = new("ap", this);

    if(!uvm_config_db#(virtual apb_if)::get(this, "", "vif", vif)) begin
        ~uvm_fatal("NO_VIF",{"virtual interface must be set for: ", get_full_name(), ".vif"});
    end
    endfunction


//RUN PHASE

    task run_phase(uvm_phase phase);
         
        apb_seq_item txn_clone;
        txn = apb-seq_item::type_id::create("txn", this);
       
        forever begin
            // Sample on the monitor clocking block
            @(vif.monitor_cb);
            if(vif.monitor_cb.PSEL == 1'b1 && 
            vif.monitor_cb.PENABLE == 1'b1 &&
            vif.monitor_cb.PREADY == 1'b1) begin
                
                // Capture the transaction details
                txn.addr = vif.monitor_cb.PADDR;
                txn.prot = vif.monitor_cb.PPROT;
                txn.is_write = vif.monitor_cb.PWRITE;
                txn.slverr = vif.monitor_cb.PSLVERR;

                if(txn.is_write) begin
                    txn.data = vif.monitor_cb.PWDATA;
                    txn.strb = vif.monitor_cb.PSTRB;
                end
                else begin
                    txn.data = vif.monitor_cb.PRDATA;
                    txn.strb = '0; // No strobe for read transactions
                end
                // Clone the transaction to protect it from the next loop iteration overwriting it
                $cast(txn_clone, txn.clone());
                
                // Broadcast the cloned transaction to subscribers (Scoreboard, Coverage)
                ap.write(txn_clone);
            end
        end
    endtask

endclass

