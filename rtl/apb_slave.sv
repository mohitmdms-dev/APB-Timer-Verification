//------------------------------------------------------------
// APB4 Register Block
//
// Description:
// Parameterizable APB4 slave implementing a timer/PWM 
// register block.
//
// Features:
// - Read/Write Registers
// - Wait State Support
// - Error Reporting
// - Byte Strobes
//------------------------------------------------------------

//------------------------------------------------------------------------------
// Register Map
//------------------------------------------------------------------------------
// Idx  Addr   Name            Type     Description
//  0   0x00   CONTROL_REG      RW      Timer control (see bit map below)
//  1   0x04   STATUS_REG       RO      Live status flags (combinational)
//  2   0x08   PERIOD_REG       RW      Counter overflow threshold
//                                      *Note: HW clamps writes of 0 up to 1.
//  3   0x0C   COMPARE_REG      RW      Compare-match threshold
//                                      *Note: Writing a value below the current 
//                                      counter triggers a compare hit on the 
//                                      next timer tick. Setting COMPARE > PERIOD 
//                                      means compare will never fire.
//  4   0x10   COUNTER_REG      RO      Live free-running counter (HW only)
//  5   0x14   IRQ_ENABLE_REG   RW      Interrupt mask (1 = enabled) [3:0]
//  6   0x18   IRQ_STATUS_REG   W1C     Interrupt flags, HW sets / SW clears [3:0]
//  7   0x1C   SCRATCH_REG      RW      General-purpose register (PSTRB demo)
//  8   0x20   PRESCALER_REG    RW      Clock divider [7:0] (Bytes 1-3 ignored).
//                                      *Note: A value of 0 means tick every clock.
//  9   0x24   CFG_REG          RW/WP   Locked config, privileged+secure only
// 10   0x28   ERR_CAPTURE      RC      First bus-error info, read-clears
//------------------------------------------------------------------------------


module apb_slave #(
    parameter int DATA_WIDTH = 32,
    parameter int ADDR_WIDTH = 8,
    parameter int TIMER_WIDTH = 16,
    parameter int WAIT_STATES =1
)(
input  logic                       PCLK,
input  logic                    PRESETn,
input  logic                       PSEL,
input  logic                    PENABLE,
input  logic                     PWRITE,
input  logic     [ADDR_WIDTH-1:0] PADDR,
input  logic    [DATA_WIDTH-1:0] PWDATA,
input  logic   [DATA_WIDTH/8-1:0] PSTRB,
input  logic   [2:0]              PPROT,

output logic    [DATA_WIDTH-1:0] PRDATA,
output logic                     PREADY, 
output logic                    PSLVERR,

input  logic   [1:0]          hw_irq_in,
output logic                        irq,
output logic              compare_match,
output logic                   overflow,
output logic                    pwm_out
);


// Local parameter to calculate the number of bits needed for the byte offset within a register

localparam int BYTE_OFFSET = $clog2(DATA_WIDTH/8);
localparam int PRESCALE_WIDTH = 8;

// Register Index Mapping

localparam int REG_CONTROL     = 0;
localparam int REG_STATUS      = 1;
localparam int REG_PERIOD      = 2;
localparam int REG_COMPARE     = 3;
localparam int REG_COUNTER     = 4;
localparam int REG_IRQ_ENABLE  = 5;
localparam int REG_IRQ_STATUS  = 6;
localparam int REG_SCRATCH     = 7;
localparam int REG_PRESCALER   = 8;
localparam int REG_CFG         = 9;
localparam int REG_ERR_CAPTURE = 10;
localparam int NUM_IMPLEMENTED_REGS = 11;

localparam int CTRL_ENABLE_BIT = 0;
localparam int CTRL_MODE_LSB   = 1;
localparam int CTRL_MODE_MSB   = 2;
localparam int CTRL_SOFT_RST   = 3;
localparam int CFG_WR_PROTECT_BIT = 16;

localparam logic [1:0] MODE_ONESHOT    = 2'b00;
localparam logic [1:0] MODE_CONTINUOUS = 2'b01;
localparam logic [1:0] MODE_PWM        = 2'b10;


logic write_en;
logic read_en;
logic wr_ok;
logic rd_ok;
logic addr_valid;
logic unaligned;
logic [ADDR_WIDTH-BYTE_OFFSET-1:0] reg_index;

logic timer_enable;
logic timer_running;
logic soft_reset;
logic [1:0] timer_mode_raw;
logic mode_oneshot;
logic mode_continuous;
logic mode_pwm;

logic tick;
logic overflow_pulse;
logic compare_match_pulse;
logic compare_hit;
logic pwm_state;

logic privileged;
logic secure;
logic priv_violation;
logic sec_violation;
    
logic [3:0] irq_pending;

logic [DATA_WIDTH-1:0]     control_reg;
logic [DATA_WIDTH-1:0]     control_next;
logic [DATA_WIDTH-1:0]     status_comb;       
    
logic [TIMER_WIDTH-1:0]    period_reg;
logic [TIMER_WIDTH-1:0]    compare_reg;
logic [TIMER_WIDTH-1:0]    counter_reg;
    
logic [3:0]                irq_enable_reg;    
logic [3:0]                irq_status_reg;
logic [3:0]                irq_status_next;
    
logic [DATA_WIDTH-1:0]     scratch_reg;
    
logic [7:0]                prescaler_reg;     
logic [PRESCALE_WIDTH-1:0] prescaler_cnt;
    
logic [DATA_WIDTH-1:0]     cfg_reg;
logic [DATA_WIDTH-1:0]     cfg_next;
    
logic [DATA_WIDTH-1:0]     err_capture_reg;
logic                      err_capture_valid;

function automatic logic [DATA_WIDTH-1:0] apply_strobe (
        input logic [DATA_WIDTH-1:0] current_val,
        input logic [DATA_WIDTH-1:0] write_val,
        input logic [DATA_WIDTH/8-1:0] strobe
    );
        logic [DATA_WIDTH-1:0] result;
        result = current_val; 
        for (int i = 0; i < DATA_WIDTH/8; i++) begin
            if (strobe[i]) begin
                result[i*8 +: 8] = write_val[i*8 +: 8];
            end
        end
        return result;
    endfunction

    assign reg_index  = PADDR[ADDR_WIDTH-1:BYTE_OFFSET];
    assign addr_valid = (reg_index < NUM_IMPLEMENTED_REGS);

    assign timer_enable    = control_reg[CTRL_ENABLE_BIT];
    assign soft_reset      = control_reg[CTRL_SOFT_RST];
    assign timer_mode_raw  = control_reg[CTRL_MODE_MSB:CTRL_MODE_LSB];

    assign mode_oneshot    = (timer_mode_raw == MODE_ONESHOT);
    assign mode_continuous = (timer_mode_raw == MODE_CONTINUOUS) || (timer_mode_raw == 2'b11);
    assign mode_pwm        = (timer_mode_raw == MODE_PWM);

    assign overflow      = overflow_pulse;
    assign compare_match = compare_match_pulse;
    assign irq_pending   = irq_status_reg & irq_enable_reg;
    assign irq           = |irq_pending;
    assign pwm_out       = mode_pwm ? pwm_state : 1'b0;

    assign privileged    = PPROT[0];
    assign secure        = ~PPROT[1];
    assign unaligned     = (PADDR[BYTE_OFFSET-1:0] != '0);

    assign write_en      = PSEL && PENABLE && PWRITE  && PREADY;
    assign read_en       = PSEL && PENABLE && !PWRITE && PREADY;

    assign priv_violation = PSEL && PENABLE && PREADY && !privileged && (reg_index == REG_CFG);
    assign sec_violation  = PSEL && PENABLE && PREADY && !secure &&
                            ((reg_index == REG_CFG) || (reg_index == REG_IRQ_ENABLE));

    generate
        if (WAIT_STATES == 0) begin : g_no_wait
            assign PREADY = 1'b1;
        end
        else begin : g_wait
            logic [$clog2(WAIT_STATES+2)-1:0] wait_cnt;
            logic access_phase;
            
            assign access_phase = PSEL && PENABLE;

            always_ff @(posedge PCLK or negedge PRESETn) begin
                if (!PRESETn)
                    wait_cnt <= '0;
                else if (access_phase && (wait_cnt < WAIT_STATES))
                    wait_cnt <= wait_cnt + 1'b1;
                else if (!access_phase) 
                    wait_cnt <= '0;
            end

            assign PREADY = access_phase && (wait_cnt >= WAIT_STATES);
        end
    endgenerate

    assign PSLVERR = PSEL && PENABLE && PREADY &&
                     (!addr_valid || unaligned || priv_violation || sec_violation);

    assign wr_ok = write_en && !PSLVERR;
    assign rd_ok = read_en  && !PSLVERR;

    always_comb begin
        PRDATA = '0;
        if (rd_ok) begin
            unique case (reg_index)
                REG_CONTROL     : PRDATA = control_reg;
                REG_STATUS      : PRDATA = status_comb;
                REG_PERIOD      : PRDATA = DATA_WIDTH'(period_reg);
                REG_COMPARE     : PRDATA = DATA_WIDTH'(compare_reg);
                REG_COUNTER     : PRDATA = DATA_WIDTH'(counter_reg);
                REG_IRQ_ENABLE  : PRDATA = { {(DATA_WIDTH-4){1'b0}}, irq_enable_reg };
                REG_IRQ_STATUS  : PRDATA = { {(DATA_WIDTH-4){1'b0}}, irq_status_reg };
                REG_SCRATCH     : PRDATA = scratch_reg;
                REG_PRESCALER   : PRDATA = DATA_WIDTH'(prescaler_reg);
                REG_CFG         : PRDATA = cfg_reg;
                REG_ERR_CAPTURE : PRDATA = err_capture_reg;
                default         : PRDATA = '0;
            endcase
        end
    end

    always_comb begin
        logic [DATA_WIDTH-1:0] temp_control;
        
        control_next = control_reg;
        control_next[CTRL_SOFT_RST] = 1'b0; 

        if (wr_ok && (reg_index == REG_CONTROL)) begin
            temp_control = apply_strobe(control_reg, PWDATA, PSTRB);
            control_next = temp_control;
            if (PSTRB[0] && PWDATA[CTRL_SOFT_RST])
                control_next[CTRL_SOFT_RST] = 1'b1;
            else
                control_next[CTRL_SOFT_RST] = 1'b0;
        end

        if (timer_enable && tick && (counter_reg >= period_reg) && mode_oneshot)
            control_next[CTRL_ENABLE_BIT] = 1'b0;
    end

    always_ff @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) control_reg <= '0;
        else          control_reg <= control_next;
    end

    always_comb begin
        logic [DATA_WIDTH-1:0] temp_cfg;
        cfg_next = cfg_reg;
        
        if (wr_ok && (reg_index == REG_CFG) && !cfg_reg[CFG_WR_PROTECT_BIT]) begin
            temp_cfg = apply_strobe(cfg_reg, PWDATA, PSTRB);
            cfg_next = temp_cfg;
        end
    end

    always_ff @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) cfg_reg <= '0;
        else          cfg_reg <= cfg_next;
    end

    always_comb begin
        irq_status_next = irq_status_reg;

        if (wr_ok && (reg_index == REG_IRQ_STATUS)) begin
            if (PSTRB[0])
                irq_status_next = irq_status_next & ~PWDATA[3:0];
        end

        if (overflow_pulse)      irq_status_next[0] = 1'b1;
        if (compare_match_pulse) irq_status_next[1] = 1'b1;
        if (hw_irq_in[0])        irq_status_next[2] = 1'b1;
        if (hw_irq_in[1])        irq_status_next[3] = 1'b1;
    end

    always_ff @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) irq_status_reg <= '0;
        else          irq_status_reg <= irq_status_next;
    end

    always_ff @(posedge PCLK or negedge PRESETn) begin
        logic [DATA_WIDTH-1:0] tmp_period;
        logic [DATA_WIDTH-1:0] tmp_compare;
        
        if (!PRESETn) begin
            period_reg     <= TIMER_WIDTH'(100);
            compare_reg    <= TIMER_WIDTH'(50);
            irq_enable_reg <= '0;
            scratch_reg    <= '0;
            prescaler_reg  <= '0;
        end
        else if (wr_ok) begin
            unique case (reg_index)
                REG_PERIOD: begin
                    tmp_period = apply_strobe(DATA_WIDTH'(period_reg), PWDATA, PSTRB);
                    if (tmp_period[TIMER_WIDTH-1:0] == '0)
                        period_reg <= TIMER_WIDTH'(1);
                    else
                        period_reg <= tmp_period[TIMER_WIDTH-1:0];
                end
                REG_COMPARE: begin
                    tmp_compare = apply_strobe(DATA_WIDTH'(compare_reg), PWDATA, PSTRB);
                    compare_reg <= tmp_compare[TIMER_WIDTH-1:0];
                end
                REG_SCRATCH: begin
                    scratch_reg <= apply_strobe(scratch_reg, PWDATA, PSTRB);
                end
                REG_IRQ_ENABLE: begin
                    if (PSTRB[0]) irq_enable_reg <= PWDATA[3:0];
                end
                REG_PRESCALER: begin
                    if (PSTRB[0]) prescaler_reg <= PWDATA[7:0];
                end
                default: ;
            endcase
        end
    end

    always_ff @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn)
            prescaler_cnt <= '0;
        else if (!timer_enable || soft_reset)
            prescaler_cnt <= '0;
        else if (prescaler_cnt == prescaler_reg[PRESCALE_WIDTH-1:0]) 
            prescaler_cnt <= '0;
        else
            prescaler_cnt <= prescaler_cnt + 1'b1;
    end

    assign tick = timer_enable && !soft_reset && 
                  (prescaler_cnt == prescaler_reg[PRESCALE_WIDTH-1:0]);

    always_ff @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            counter_reg         <= '0;
            overflow_pulse      <= 1'b0;
            compare_match_pulse <= 1'b0;
            compare_hit         <= 1'b0;
        end
        else if (soft_reset) begin
            counter_reg         <= '0;
            overflow_pulse      <= 1'b0;
            compare_match_pulse <= 1'b0;
            compare_hit         <= 1'b0;
        end
        else if (timer_enable) begin
            overflow_pulse      <= 1'b0;
            compare_match_pulse <= 1'b0;

            if (tick) begin
                if (counter_reg >= compare_reg) begin
                    if (!compare_hit) begin
                        compare_match_pulse <= 1'b1;
                        compare_hit         <= 1'b1;
                    end
                end

                if (counter_reg >= period_reg) begin
                    counter_reg    <= '0;
                    overflow_pulse <= 1'b1;
                    compare_hit    <= 1'b0; 
                end
                else begin
                    counter_reg <= counter_reg + 1'b1;
                end
            end
            
            if (wr_ok && (reg_index == REG_COMPARE)) begin
                compare_hit <= 1'b0;
            end
        end
        else begin
            overflow_pulse      <= 1'b0;
            compare_match_pulse <= 1'b0;
            compare_hit         <= 1'b0; 
        end
    end

    always_ff @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn)
            pwm_state <= 1'b0;
        else if (soft_reset)
            pwm_state <= 1'b0;
        else
            pwm_state <= mode_pwm && timer_enable && (counter_reg < compare_reg);
    end

    assign timer_running = timer_enable && !soft_reset;
    
    always_comb begin
        status_comb = '0;
        status_comb[0] = timer_enable;
        status_comb[1] = timer_running;
        status_comb[2] = compare_match_pulse;
        status_comb[3] = overflow_pulse;
        status_comb[4] = irq;
    end

    always_ff @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            err_capture_reg   <= '0;
            err_capture_valid <= 1'b0;
        end
        else if (PSLVERR && !err_capture_valid) begin
            err_capture_reg       <= '0;
            err_capture_reg[7:0]  <= PADDR[7:0]; 
            err_capture_reg[8]    <= unaligned;
            err_capture_reg[9]    <= priv_violation;
            err_capture_reg[10]   <= sec_violation;
            err_capture_reg[31]   <= 1'b1;
            err_capture_valid     <= 1'b1;
        end
        else if (rd_ok && (reg_index == REG_ERR_CAPTURE)) begin
            err_capture_reg   <= '0;
            err_capture_valid <= 1'b0;
        end
    end

endmodule