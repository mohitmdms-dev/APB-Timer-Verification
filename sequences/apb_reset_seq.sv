class apb_reset_seq extends apb_base_seq;

    `uvm_object_utils(apb_reset_seq)

    function new(string name = "apb_reset_seq");
        super.new(name);
    endfunction

    virtual task body();
        bit [31:0] before_rst, after_rst;

        write_reg(8'h08, 32'd500);
        write_reg(8'h00, 32'h3);
        #300ns;
        read_reg(8'h10, before_rst);

        write_reg(8'h00, 32'hB);            // SOFT_RST
        read_reg(8'h10, after_rst);
        `uvm_info("RST", $sformatf("COUNTER before=%0d after=%0d", before_rst, after_rst), UVM_LOW)

        if (after_rst >= before_rst)
            `uvm_error("RST", "SOFT_RST did not restart the counter")
        check_reg(8'h00, 32'h3, "SOFT_RST bit self-cleared");
        write_reg(8'h00, 32'h0);
    endtask

endclass
