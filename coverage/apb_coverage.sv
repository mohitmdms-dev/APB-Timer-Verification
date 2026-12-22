class apb_coverage extends uvm_subscriber #(apb_seq_item);

    `uvm_component_utils(apb_coverage)

    apb_seq_item txn;

    covergroup apb_cg;
        option.per_instance = 1;

        cp_dir: coverpoint txn.is_write {
            bins read  = {0};
            bins write = {1};
        }

        cp_addr: coverpoint txn.addr {
            bins control     = {8'h00};
            bins status      = {8'h04};
            bins period      = {8'h08};
            bins compare     = {8'h0C};
            bins counter     = {8'h10};
            bins irq_enable  = {8'h14};
            bins irq_status  = {8'h18};
            bins scratch     = {8'h1C};
            bins prescaler   = {8'h20};
            bins cfg         = {8'h24};
            bins err_capture = {8'h28};
            bins out_of_range = {[8'h2C : 8'hFF]};
        }

        cp_error: coverpoint txn.slverr {
            bins no_err = {0};
            bins err    = {1};
        }

        cp_prot: coverpoint txn.prot {
            bins user_secure       = {3'b000};
            bins priv_secure       = {3'b001};
            bins user_nonsecure    = {3'b010};
            bins priv_nonsecure    = {3'b011};
        }

        // Cross Coverage: errors on both reads and writes
        cr_dir_x_err: cross cp_dir, cp_error;
    endgroup

    function new(string name = "apb_coverage", uvm_component parent = null);
        super.new(name, parent);
        apb_cg = new();
    endfunction

    virtual function void write(apb_seq_item t);
        txn = t;
        apb_cg.sample();
    endfunction

    function void report_phase(uvm_phase phase);
        `uvm_info("COV", $sformatf("Functional coverage = %0.1f%%", apb_cg.get_inst_coverage()), UVM_NONE)
    endfunction

endclass
