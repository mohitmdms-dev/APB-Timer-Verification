class apb_error_seq extends apb_base_seq;

    `uvm_object_utils(apb_error_seq)

    function new(string name = "apb_error_seq");
        super.new(name);
    endfunction

    virtual task body();
        apb_seq_item req = apb_seq_item::type_id::create("req");

        `uvm_info("ERR_SEQ", "Starting Error Injection Sequence", UVM_LOW)

        // 1. Force an Unaligned Access (Address not ending in 2'b00)
        start_item(req);
        if (!req.randomize() with { addr == 32'h01; is_write == 1; }) begin
            `uvm_error("RAND_FAIL", "Failed to randomize unaligned txn")
        end
        finish_item(req);

        // 2. Force a Privilege Violation (Write to CFG_REG [0x24] in User Mode [PROT[0]=0])
        start_item(req);
        if (!req.randomize() with { addr == 32'h24; prot == 3'b000; is_write == 1; }) begin
            `uvm_error("RAND_FAIL", "Failed to randomize privilege violation txn")
        end
        finish_item(req);

        // 3. Read the ERR_CAPTURE register (0x28) to verify it logged the fault
        read_reg(32'h28, req.data);
        
        `uvm_info("ERR_SEQ", "Error Injection Sequence Complete", UVM_LOW)
    endtask

endclass