class apb_base_seq extends uvm_sequence #(apb_seq_item);

    `uvm_object_utils(apb_base_seq)

    //constructor
    function new(string name = "apb_base_seq");
        super.new(name);
    endfunction

    //task body 
    virtual task body();
        `uvm_info("BASE_SEQ", "Executing base sequence (No operations)", UVM_LOW)
    endtask

    //high level api: write register
    virtual task write_reg(input bit [31:0] addr, input bit [31:0] data, input bit [3:0] strb = 4'b1111);
        apb_seq_item req = apb_seq_item::type_id::create("req");
        
        start_item(req);
        // We bypass randomize() here because we are explicitly targeting a register
        req.addr     = addr;
        req.data     = data;
        req.is_write = 1'b1;
        req.strb     = strb;
        req.prot     = 3'b001; // Privileged, Secure by default
        finish_item(req);
    endtask

    //high level api: read register
    virtual task read_reg(input bit [31:0] addr, output bit [31:0] data);
        apb_seq_item req = apb_seq_item::type_id::create("req");
        
        start_item(req);
        req.addr     = addr;
        req.is_write = 1'b0;
        req.strb     = 4'b0000;
        req.prot     = 3'b001;
        finish_item(req);
        
        // Extract the read data from the transaction after the driver completes it
        data = req.data;
    endtask 
endclass
