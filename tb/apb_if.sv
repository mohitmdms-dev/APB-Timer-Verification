interface apb_if #(
    parameter ADDR_WIDTH = 32,
    parameter DATA_WIDTH = 32
)(
    input logic PCLK, 
    input logic PRESETn
);

//Bus signals
logic [ADDR_WIDTH-1:0]    PADDR;
logic [2:0]               PPROT;
logic                      PSEL;
logic                   PENABLE;
logic                    PWRITE;
logic [DATA_WIDTH-1:0]   PWDATA;
logic [DATA_WIDTH/8-1:0]  PSTRB;
    
logic                    PREADY;
logic [DATA_WIDTH-1:0]   PRDATA;
logic                   PSLVERR;

//Master Clocking block

clocking master_cb @(posedge PCLK);
    default input #1ns output #1ns;
    
    // TB driving out to DUT
    output PADDR;
    output PPROT;
    output PSEL;
    output PENABLE;
    output PWRITE;
    output PWDATA;
    output PSTRB;

    // TB sampling in from DUT
    input PREADY;
    input PRDATA;
    input PSLVERR;
endclocking


//Passive Clocking block

clocking monitor_cb @(posedge PCLK);
    default input #1ns output #1ns;
    
    input PADDR;
    input PPROT;
    input PSEL;
    input PENABLE;
    input PWRITE;
    input PWDATA;
    input PSTRB;
    input PREADY;
    input PRDATA;
    input PSLVERR;
endclocking

endinterface