class apb_timer_seq extends apb_base_seq;

    `uvm_object_utils(apb_timer_seq)

    function new(string name = "apb_timer_seq");
        super.new(name);
    endfunction

    virtual task body();
        bit [31:0] data;

        // One-shot
        write_reg(8'h08, 32'd20);           // PERIOD  = 20
        write_reg(8'h0C, 32'd10);           // COMPARE = 10
        write_reg(8'h00, 32'h1);            // ENABLE = 1, one-shot
        #400ns;
        check_reg(8'h00, 32'h0, "One-shot: ENABLE auto-cleared");
        check_reg(8'h18, 32'h3, "One-shot: overflow + compare flags set");
        write_reg(8'h18, 32'h3);

        // Continuous
        write_reg(8'h00, 32'h3);            // ENABLE = 1, continuous
        #100ns;
        read_reg(8'h10, data);
        if (data == 0 || data > 20)
            `uvm_error("TIMER", $sformatf("Continuous: COUNTER=%0d out of range", data))
        write_reg(8'h00, 32'h0);

        // PWM
        write_reg(8'h00, 32'h5);            // ENABLE = 1, PWM
        #300ns;
        write_reg(8'h00, 32'h0);
    endtask

endclass
