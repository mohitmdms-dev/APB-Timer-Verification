class apb_random_seq extends apb_base_seq;

    `uvm_object_utils(apb_random_seq)

    rand int num_txns;
    constraint c_txns { num_txns inside {[50:200]}; }

    function new(string name = "apb_random_seq");
        super.new(name);
    endfunction

    virtual task body();
        apb_seq_item req;
        `uvm_info("RAND_SEQ", $sformatf("Generating %0d random transfers", num_txns), UVM_LOW)
        repeat (num_txns) begin
            req = apb_seq_item::type_id::create("req");
            start_item(req);
            if (!req.randomize() with { prot dist {3'b001 := 7, 3'b000 := 1,
                                                  3'b010 := 1, 3'b011 := 1}; })
                `uvm_error("RAND_SEQ", "Randomization failed")
            finish_item(req);
        end
    endtask

endclass
