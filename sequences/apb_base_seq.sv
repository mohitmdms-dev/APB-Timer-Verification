class apb_base_seq extends uvm_sequence #(apb_seq_item);

    `uvm_object_utils(apb_base_seq)

    bit last_slverr;

    function new(string name = "apb_base_seq");
        super.new(name);
    endfunction

    task write_reg(bit [7:0] addr, bit [31:0] data,
                   bit [3:0] strb = 4'b1111, bit [2:0] prot = 3'b001);
        apb_seq_item req = apb_seq_item::type_id::create("req");
        start_item(req);
        req.addr     = addr;
        req.data     = data;
        req.is_write = 1'b1;
        req.strb     = strb;
        req.prot     = prot;
        finish_item(req);
        last_slverr  = req.slverr;
    endtask

    task read_reg(bit [7:0] addr, output bit [31:0] data, input bit [2:0] prot = 3'b001);
        apb_seq_item req = apb_seq_item::type_id::create("req");
        start_item(req);
        req.addr     = addr;
        req.is_write = 1'b0;
        req.strb     = 4'b0000;
        req.prot     = prot;
        finish_item(req);
        data         = req.data;
        last_slverr  = req.slverr;
    endtask

    //read and compare
    task check_reg(bit [7:0] addr, bit [31:0] expected, string what);
        bit [31:0] data;
        read_reg(addr, data);
        if (data !== expected)
            `uvm_error("CHECK", $sformatf("%s: addr 0x%02h expected 0x%08h, got 0x%08h", what, addr, expected, data))
        else
            `uvm_info("CHECK", $sformatf("%s: OK (0x%08h)", what, data), UVM_LOW)
    endtask

endclass
