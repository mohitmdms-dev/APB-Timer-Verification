`timescale 1ns/1ps

import uvm_pkg::*;
`include "uvm_macros.svh"

// Import all your package files here (or compile them in your Makefile)
// import apb_pkg::*; 

module tb_top;


    // Clock and Reset Generation

    logic PCLK;
    logic PRESETn;

    initial begin
        PCLK = 0;
        forever #5 PCLK = ~PCLK; // 100MHz Clock (10ns period)
    end

    initial begin
        PRESETn = 0;
        #25 PRESETn = 1; // Release reset after 2.5 clock cycles
    end

    // Physical Interface Instantiation

    apb_if #(
        .DATA_WIDTH(32), 
        .ADDR_WIDTH(8)
    ) vif (
        .PCLK(PCLK), 
        .PRESETn(PRESETn)
    );

    // Dummy signals for DUT external pins
    logic [1:0] hw_irq_in = 2'b00;
    logic       irq;
    logic       overflow;
    logic       compare_match;
    logic       pwm_out;


    // DUT Instantiation

    apb_slave #(
        .DATA_WIDTH(32),
        .ADDR_WIDTH(8),
        .TIMER_WIDTH(16),
        .WAIT_STATES(1)
    ) dut (
        // APB Interface connections
        .PCLK(vif.PCLK),
        .PRESETn(vif.PRESETn),
        .PSEL(vif.PSEL),
        .PENABLE(vif.PENABLE),
        .PWRITE(vif.PWRITE),
        .PADDR(vif.PADDR),
        .PWDATA(vif.PWDATA),
        .PSTRB(vif.PSTRB),
        .PPROT(vif.PPROT),
        
        .PRDATA(vif.PRDATA),
        .PREADY(vif.PREADY),
        .PSLVERR(vif.PSLVERR),
        
        // External Peripheral connections
        .hw_irq_in(hw_irq_in),
        .irq(irq),
        .overflow(overflow),
        .compare_match(compare_match),
        .pwm_out(pwm_out)
    );


    // UVM Bootstrap

    initial begin
        // Store the virtual interface handle in the global configuration database
        // so the dynamic UVM classes (Driver/Monitor/Scoreboard) can retrieve it.
        uvm_config_db#(virtual apb_if)::set(null, "uvm_test_top", "vif", vif);

        // Start the UVM Phasing Machine. 
        // The specific test to run is provided via command line: +UVM_TESTNAME=timer_test
        run_test();
    end


    // Waveform Dumping (Optional, tool specific)

    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_top);
    end

endmodule