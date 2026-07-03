class apb_irq_seq extends apb_base_seq;

    `uvm_object_utils(apb_irq_seq)

    function new(string name = "apb_irq_seq");
        super.new(name);
    endfunction

    virtual task body();
        bit [31:0] read_data;

        `uvm_info("IRQ_SEQ", "Starting Interrupt Verification Sequence", UVM_LOW)

        // 1. Enable Overflow (Bit 0) and Compare (Bit 1) Interrupts in IRQ_ENABLE_REG (0x14)
        write_reg(32'h14, 32'h0000_0003);

        // 2. Set Period to a short duration and start the timer
        write_reg(32'h08, 32'd20);    // PERIOD = 20
        write_reg(32'h0C, 32'd10);    // COMPARE = 10
        write_reg(32'h00, 32'd1);     // ENABLE = 1 (Continuous Mode)

        // 3. Poll the IRQ_STATUS_REG (0x18) until an interrupt fires
        read_data = 0;
        while (read_data == 0) begin
            read_reg(32'h18, read_data);
        end

        `uvm_info("IRQ_SEQ", $sformatf("Interrupt detected! IRQ_STATUS = 0x%0h", read_data), UVM_LOW)

        // 4. Clear the active interrupts by writing back the exact value (W1C behavior)
        write_reg(32'h18, read_data);
        
        // 5. Read back to ensure they cleared
        read_reg(32'h18, read_data);
        if (read_data !== 0) begin
            `uvm_error("IRQ_SEQ", "Failed to clear interrupts via W1C!")
        end

        `uvm_info("IRQ_SEQ", "Interrupt Verification Sequence Complete", UVM_LOW)
    endtask

endclass