class apb_monitor extends uvm_monitor;

    `uvm_component_utils(apb_monitor)

    virtual apb_if vif;
    uvm_analysis_port #(apb_seq_item) ap;

    function new(string name = "apb_monitor", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        ap = new("ap", this);
        if (!uvm_config_db#(virtual apb_if)::get(this, "", "vif", vif))
            `uvm_fatal("NO_VIF", {"virtual interface must be set for: ", get_full_name(), ".vif"})
    endfunction

    task run_phase(uvm_phase phase);
        apb_seq_item txn;
        forever begin
            @(vif.monitor_cb);
            if (vif.monitor_cb.PSEL === 1'b1 && vif.monitor_cb.PENABLE === 1'b1 &&
                vif.monitor_cb.PREADY === 1'b1) begin
                txn = apb_seq_item::type_id::create("txn");
                txn.addr     = vif.monitor_cb.PADDR;
                txn.prot     = vif.monitor_cb.PPROT;
                txn.is_write = vif.monitor_cb.PWRITE;
                txn.slverr   = vif.monitor_cb.PSLVERR;
                if (txn.is_write) begin
                    txn.data = vif.monitor_cb.PWDATA;
                    txn.strb = vif.monitor_cb.PSTRB;
                end
                else begin
                    txn.data = vif.monitor_cb.PRDATA;
                    txn.strb = 4'b0000;
                end
                `uvm_info("MON", txn.convert2string(), UVM_HIGH)
                ap.write(txn);
            end
        end
    endtask

endclass
