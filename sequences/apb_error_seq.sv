class apb_error_seq extends apb_base_seq;

    `uvm_object_utils(apb_error_seq)

    function new(string name = "apb_error_seq");
        super.new(name);
    endfunction

    task expect_err(bit exp, string what);
        if (last_slverr !== exp)
            `uvm_error("ERR_SEQ", $sformatf("%s: expected PSLVERR=%0b", what, exp))
    endtask

    virtual task body();
        write_reg(8'h1C, 32'hAAAA_AAAA);

        // 1. Unaligned write
        write_reg(8'h1D, 32'h1234_5678);
        expect_err(1, "Unaligned write");
        check_reg(8'h1C, 32'hAAAA_AAAA, "Unaligned write had no effect");

        // 2. ERR_CAPTURE keeps the first error
        write_reg(8'hFC, 32'h0);
        expect_err(1, "Out-of-range write");
        check_reg(8'h28, 32'h8000_011D, "ERR_CAPTURE = first error");
        check_reg(8'h28, 32'h0,         "ERR_CAPTURE cleared by read");

        // 3. Privilege violation (user mode write to CFG)
        write_reg(8'h24, 32'hFF, 4'hF, 3'b000);
        expect_err(1, "User write to CFG");
        check_reg(8'h28, 32'h8000_0224, "ERR_CAPTURE = privilege error");

        // 4. Security violation (non-secure write to IRQ_ENABLE)
        write_reg(8'h14, 32'hF, 4'hF, 3'b011);
        expect_err(1, "Non-secure write to IRQ_ENABLE");
        check_reg(8'h14, 32'h0, "IRQ_ENABLE unchanged");
        check_reg(8'h28, 32'h8000_0414, "ERR_CAPTURE = security error");

        // 5. CFG lock
        write_reg(8'h24, 32'h0001_00AB);
        write_reg(8'h24, 32'h0000_0000);
        expect_err(0, "Write to locked CFG is ignored, not an error");
        check_reg(8'h24, 32'h0001_00AB, "CFG locked until reset");
    endtask

endclass
