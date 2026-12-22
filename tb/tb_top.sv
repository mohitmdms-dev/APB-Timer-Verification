`timescale 1ns/1ps

module tb_top;

    import uvm_pkg::*;
    import apb_pkg::*;

    // Clock and Reset Generation
    logic PCLK;
    logic PRESETn;

    initial begin
        PCLK = 0;
        forever #5 PCLK = ~PCLK;          // 100MHz Clock
    end

    initial begin
        PRESETn = 0;
        repeat (3) @(posedge PCLK);
        PRESETn <= 1;
    end

    // Physical Interface Instantiation
    apb_if vif (.PCLK(PCLK), .PRESETn(PRESETn));

    initial vif.hw_irq_in = 2'b00;

    // DUT Instantiation
    apb_slave #(
        .DATA_WIDTH (32),
        .ADDR_WIDTH (8),
        .TIMER_WIDTH(16),
        .WAIT_STATES(1)
    ) dut (
        .PCLK         (PCLK),
        .PRESETn      (PRESETn),
        .PSEL         (vif.PSEL),
        .PENABLE      (vif.PENABLE),
        .PWRITE       (vif.PWRITE),
        .PADDR        (vif.PADDR),
        .PWDATA       (vif.PWDATA),
        .PSTRB        (vif.PSTRB),
        .PPROT        (vif.PPROT),
        .PRDATA       (vif.PRDATA),
        .PREADY       (vif.PREADY),
        .PSLVERR      (vif.PSLVERR),
        .hw_irq_in    (vif.hw_irq_in),
        .irq          (vif.irq),
        .overflow     (vif.overflow),
        .compare_match(vif.compare_match),
        .pwm_out      (vif.pwm_out)
    );

    // UVM Bootstrap
    initial begin
        uvm_config_db#(virtual apb_if)::set(null, "*", "vif", vif);
        run_test();
    end

    // Waveform Dumping
    initial begin
        if ($test$plusargs("DUMP")) begin
            $dumpfile("dump.vcd");
            $dumpvars(0, tb_top);
        end
    end

endmodule
