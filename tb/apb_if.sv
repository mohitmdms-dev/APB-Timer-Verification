interface apb_if #(
    parameter int ADDR_WIDTH = 8,
    parameter int DATA_WIDTH = 32
)(
    input logic PCLK,
    input logic PRESETn
);

    //Bus signals
    logic [ADDR_WIDTH-1:0]   PADDR;
    logic [2:0]              PPROT;
    logic                    PSEL;
    logic                    PENABLE;
    logic                    PWRITE;
    logic [DATA_WIDTH-1:0]   PWDATA;
    logic [DATA_WIDTH/8-1:0] PSTRB;

    logic                    PREADY;
    logic [DATA_WIDTH-1:0]   PRDATA;
    logic                    PSLVERR;

    //Timer pins
    logic [1:0]              hw_irq_in;
    logic                    irq;
    logic                    overflow;
    logic                    compare_match;
    logic                    pwm_out;

    //Master Clocking block
    clocking master_cb @(posedge PCLK);
        default input #1ns output #1ns;
        output PADDR, PPROT, PSEL, PENABLE, PWRITE, PWDATA, PSTRB;
        input  PREADY, PRDATA, PSLVERR;
    endclocking

    //Passive Clocking block
    clocking monitor_cb @(posedge PCLK);
        default input #1ns;
        input PRESETn;
        input PADDR, PPROT, PSEL, PENABLE, PWRITE, PWDATA, PSTRB;
        input PREADY, PRDATA, PSLVERR;
        input hw_irq_in, irq, overflow, compare_match, pwm_out;
    endclocking

endinterface
