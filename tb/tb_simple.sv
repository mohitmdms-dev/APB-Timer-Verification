`timescale 1ns/1ps

module tb_simple;

    logic        PCLK, PRESETn;
    logic        PSEL, PENABLE, PWRITE;
    logic [7:0]  PADDR;
    logic [31:0] PWDATA;
    logic [3:0]  PSTRB;
    logic [2:0]  PPROT;
    logic [31:0] PRDATA;
    logic        PREADY, PSLVERR;

    logic [1:0]  hw_irq_in = 2'b00;
    logic        irq, overflow, compare_match, pwm_out;

    int errors = 0;

    initial begin
        PCLK = 0;
        forever #5 PCLK = ~PCLK;
    end

    apb_slave #(.DATA_WIDTH(32), .ADDR_WIDTH(8), .WAIT_STATES(1)) dut (.*);

    // APB tasks
    task apb_write(input logic [7:0] addr, input logic [31:0] data,
                   input logic [2:0] prot = 3'b001);
        @(posedge PCLK);
        PSEL <= 1; PENABLE <= 0; PWRITE <= 1;           // SETUP
        PADDR <= addr; PWDATA <= data; PSTRB <= 4'hF; PPROT <= prot;
        @(posedge PCLK);
        PENABLE <= 1;                                   // ACCESS
        @(posedge PCLK);
        while (!PREADY) @(posedge PCLK);                // wait states
        PSEL <= 0; PENABLE <= 0;
    endtask

    task apb_read(input logic [7:0] addr, output logic [31:0] data);
        @(posedge PCLK);
        PSEL <= 1; PENABLE <= 0; PWRITE <= 0;
        PADDR <= addr; PSTRB <= 4'h0; PPROT <= 3'b001;
        @(posedge PCLK);
        PENABLE <= 1;
        @(posedge PCLK);
        while (!PREADY) @(posedge PCLK);
        data = PRDATA;
        PSEL <= 0; PENABLE <= 0;
    endtask

    task check(input logic [7:0] addr, input logic [31:0] exp, input string what);
        logic [31:0] d;
        apb_read(addr, d);
        if (d !== exp) begin
            $display("FAIL: %s  expected 0x%08h got 0x%08h", what, exp, d);
            errors++;
        end
        else
            $display("PASS: %s", what);
    endtask

    // PWM check: pwm_out should be high for COMPARE cycles every PERIOD+1 cycles
    task check_pwm(input int period, input int compare);
        int high;
        high = 0;
        apb_write(8'h08, period);
        apb_write(8'h0C, compare);
        apb_write(8'h00, 32'h5);                        // ENABLE, MODE=PWM
        repeat (2*(period+1)) @(posedge PCLK);          // settle
        repeat (period+1) begin                         // measure one period
            @(posedge PCLK);
            if (pwm_out) high++;
        end
        apb_write(8'h00, 32'h0);
        if (high != compare) begin
            $display("FAIL: PWM P=%0d C=%0d  high=%0d cycles, expected %0d", period, compare, high, compare);
            errors++;
        end
        else
            $display("PASS: PWM P=%0d C=%0d  duty %0d/%0d", period, compare, high, period+1);
    endtask

    // Test
    initial begin
        $dumpfile("simple_waves.vcd");
        $dumpvars(0, tb_simple);

        PSEL = 0; PENABLE = 0; PWRITE = 0; PADDR = 0; PWDATA = 0; PSTRB = 0; PPROT = 0;
        PRESETn = 0;
        repeat (3) @(posedge PCLK);
        PRESETn <= 1;

        // Registers
        check(8'h08, 32'd100, "PERIOD reset value");
        apb_write(8'h1C, 32'hDEADBEEF);
        check(8'h1C, 32'hDEADBEEF, "SCRATCH write/read");

        // PWM at several duty cycles
        check_pwm(9, 3);
        check_pwm(9, 7);
        check_pwm(19, 10);

        // Errors
        apb_write(8'h1D, 32'h12345678);                 // unaligned
        check(8'h1C, 32'hDEADBEEF, "Unaligned write ignored");
        check(8'h28, 32'h8000011D, "ERR_CAPTURE = unaligned 0x1D");
        apb_write(8'h24, 32'h000100AB);                 // CFG + lock
        apb_write(8'h24, 32'h00000000);
        check(8'h24, 32'h000100AB, "CFG lock is sticky");

        if (errors == 0) $display("\n*** ALL CHECKS PASSED ***");
        else             $display("\n*** %0d CHECK(S) FAILED ***", errors);
        $finish;
    end

endmodule
