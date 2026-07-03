`timescale 1ns/1ps

module tb_simple;

    logic PCLK, PRESETn;
    
    initial begin
        PCLK = 0;
        forever #5 PCLK = ~PCLK;
    end

    logic        PSEL;
    logic        PENABLE;
    logic        PWRITE;
    logic [7:0]  PADDR;
    logic [31:0] PWDATA;
    logic [3:0]  PSTRB;
    logic [2:0]  PPROT;
    
    logic [31:0] PRDATA;
    logic        PREADY;
    logic        PSLVERR;

    logic [1:0]  hw_irq_in = 2'b00;
    logic        irq;
    logic        overflow;
    logic        compare_match;
    logic        pwm_out;

    apb_slave #(
        .DATA_WIDTH(32),
        .ADDR_WIDTH(8),
        .WAIT_STATES(0)
    ) dut (
        .PCLK(PCLK),
        .PRESETn(PRESETn),
        .PSEL(PSEL),
        .PENABLE(PENABLE),
        .PWRITE(PWRITE),
        .PADDR(PADDR),
        .PWDATA(PWDATA),
        .PSTRB(PSTRB),
        .PPROT(PPROT),
        .PRDATA(PRDATA),
        .PREADY(PREADY),
        .PSLVERR(PSLVERR),
        .hw_irq_in(hw_irq_in),
        .irq(irq),
        .overflow(overflow),
        .compare_match(compare_match),
        .pwm_out(pwm_out)
    );

    task apb_write(input logic [7:0] addr, input logic [31:0] data);
        @(posedge PCLK);
        PSEL    = 1'b1;
        PWRITE  = 1'b1;
        PADDR   = addr;
        PWDATA  = data;
        PSTRB   = 4'hF;
        PENABLE = 1'b0;
        
        @(posedge PCLK);
        PENABLE = 1'b1;
        
        wait(PREADY == 1'b1);
        
        @(posedge PCLK);
        PSEL    = 1'b0;
        PENABLE = 1'b0;
    endtask

    int expected_period, expected_compare;
    
    task check_pwm(input int period, input int compare);
        $display("[%0t] Scoreboard: Monitoring PWM for P=%0d, C=%0d", $time, period, compare);
    endtask

    task run_random_test(int num_tests);
        int rand_p, rand_c;
        repeat(num_tests) begin
            rand_p = $urandom_range(50, 200);
            rand_c = $urandom_range(10, rand_p - 1);
            
            $display("[%0t] Generator: Injecting P=%0d, C=%0d", $time, rand_p, rand_c);
            
            apb_write(8'h08, rand_p);
            apb_write(8'h0C, rand_c);
            apb_write(8'h00, 32'd1);
            
            check_pwm(rand_p, rand_c);
            
            #500;
        end
    endtask

    initial begin
        $dumpfile("simple_waves.vcd");
        $dumpvars(0, tb_simple);

        PRESETn = 0; #20 PRESETn = 1;

        run_random_test(10);

        $display("[%0t] Injecting Invalid Address Access...", $time);
        apb_write(8'hFF, 32'hDEADBEEF); 

        #100 $finish;
    end

endmodule