class apb_irq_seq extends apb_base_seq;

    `uvm_object_utils(apb_irq_seq)

    function new(string name = "apb_irq_seq");
        super.new(name);
    endfunction

    virtual task body();
        bit [31:0] irq_status;

        write_reg(8'h14, 32'h3);            // enable overflow + compare IRQs
        write_reg(8'h08, 32'd20);           // PERIOD  = 20
        write_reg(8'h0C, 32'd10);           // COMPARE = 10
        write_reg(8'h00, 32'h3);            // ENABLE, continuous mode

        // poll IRQ_STATUS
        do read_reg(8'h18, irq_status); while (irq_status == 0);
        `uvm_info("IRQ_SEQ", $sformatf("Interrupt seen, IRQ_STATUS=0x%0h", irq_status), UVM_LOW)

        // stop the timer
        write_reg(8'h00, 32'h0);
        read_reg(8'h18, irq_status);
        check_reg(8'h04, 32'h10, "STATUS.irq is set");

        // W1C
        write_reg(8'h18, 32'h0);
        check_reg(8'h18, irq_status, "W1C: writing 0 keeps flags");
        write_reg(8'h18, irq_status);
        check_reg(8'h18, 32'h0, "W1C: writing 1 clears flags");
        check_reg(8'h04, 32'h0, "STATUS.irq is clear");
    endtask

endclass
