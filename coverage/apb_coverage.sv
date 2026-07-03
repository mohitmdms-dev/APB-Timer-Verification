class apb_coverage extends uvm_subscriber #(apb_seq_item);

    `uvm_component_utils(apb_coverage)

    // The transaction being sampled
    apb_seq_item txn;

    // Covergroups

    covergroup apb_cg;
        option.per_instance = 1;

        // Coverpoint 1: Did we test both Reads and Writes?
        cp_dir: coverpoint txn.is_write {
            bins read  = {0};
            bins write = {1};
        }

        // Coverpoint 2: Did we hit the major register addresses?
        cp_addr: coverpoint txn.addr {
            bins control   = {32'h00};
            bins status    = {32'h04};
            bins period    = {32'h08};
            bins compare   = {32'h0C};
            bins prescaler = {32'h20};
            bins cfg_reg   = {32'h24};
            bins out_of_bounds = {[32'h2C : 32'hFF]};
        }

        // Coverpoint 3: Did we successfully trigger APB errors?
        cp_error: coverpoint txn.slverr {
            bins no_err = {0};
            bins err    = {1};
        }

        // Coverpoint 4: Did we test different protection/security levels?
        cp_prot: coverpoint txn.prot {
            bins normal_secure     = {3'b000};
            bins priv_secure       = {3'b001};
            bins normal_nonsecure  = {3'b010};
            bins priv_nonsecure    = {3'b011};
        }

        // Cross Coverage: Did we get errors on BOTH reads and writes?
        cr_dir_x_err: cross cp_dir, cp_error;
        
    endcovergroup


    // Constructor

    function new(string name = "apb_coverage", uvm_component parent = null);
        super.new(name, parent);
        apb_cg = new();
    endfunction


    // Write Function (Called by the Monitor's Analysis Port)

    virtual function void write(apb_seq_item t);
        // Store the transaction and trigger the covergroup to sample
        txn = t;
        apb_cg.sample();
    endfunction

endclass