class apb_random_seq extends apb_base_seq;

    `uvm_object_utils(apb_random_seq)

    rand int num_txns;

    // Run between 50 and 200 random transactions
    constraint c_txns { soft num_txns inside {[50:200]}; }

    function new(string name = "apb_random_seq");
        super.new(name);
    endfunction

    virtual task body();
        apb_seq_item req = apb_seq_item::type_id::create("req");

        `uvm_info("RAND_SEQ", $sformatf("Generating %0d random transactions", num_txns), UVM_LOW)

        for (int i = 0; i < num_txns; i++) begin
            start_item(req);
            if (!req.randomize()) begin
                `uvm_error("RAND_SEQ", "Randomization failed!")
            end
            finish_item(req);
        end

        `uvm_info("RAND_SEQ", "Random Traffic Sequence Complete", UVM_LOW)
    endtask

endclass