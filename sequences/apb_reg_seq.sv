class apb_reg_seq extends apb_base_seq;

    `uvm_object_utils(apb_reg_seq)

    function new(string name = "apb_reg_seq");
        super.new(name);
    endfunction

    virtual task body();
        // Reset values
        check_reg(8'h08, 32'd100, "PERIOD reset value");
        check_reg(8'h0C, 32'd50,  "COMPARE reset value");
        check_reg(8'h1C, 32'h0,   "SCRATCH reset value");

        // Write and read back
        write_reg(8'h1C, 32'hDEAD_BEEF);
        check_reg(8'h1C, 32'hDEAD_BEEF, "SCRATCH write/read");

        // Byte strobes
        write_reg(8'h1C, 32'h1122_3344, 4'b0101);
        check_reg(8'h1C, 32'hDE22_BE44, "SCRATCH byte strobes");

        // PERIOD = 0 is clamped to 1
        write_reg(8'h08, 32'd0);
        check_reg(8'h08, 32'd1, "PERIOD clamp");

        // PRESCALER is only 8 bits
        write_reg(8'h20, 32'hFFFF_FF12);
        check_reg(8'h20, 32'h12, "PRESCALER width");

        // Read-only register
        write_reg(8'h10, 32'h1234);
        check_reg(8'h10, 32'h0, "COUNTER is read-only");
    endtask

endclass
