class apb_scoreboard extends uvm_scoreboard;

    `uvm_component_utils(apb_scoreboard)

    //analysis export to connect to the monitor's analysis port
    uvm_analysis_export #(apb_seq_item) ap;
    uvm_tlm_analysis_fifo #(apb_seq_item) fifo;

    // Virtual interface to monitor the physical hardware pins (IRQ, PWM)
    virtual apb_if vif;

    //Shadow Registers 
    bit        timer_enabled;
    bit        soft_reset;
    bit [1:0]  timer_mode;
    bit [15:0] period_val;
    bit [15:0] compare_val;
    bit [7:0]  prescaler_val;
    
    // Internal Predictor State
    bit [7:0]  sw_prescaler_cnt;
    bit [15:0] sw_counter;
    bit        expected_pwm;
    bit        compare_hit;

    //constructor
    function new(string name = "apb_scoreboard", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    //build phase
    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        apb_export = new("apb_export", this);
        apb_fifo = new("fifo", this);

        // Fetch virtual interface to snoop hardware pins directly
        if (!uvm_config_db#(virtual apb_if)::get(this, "", "vif", vif)) begin
            `uvm_fatal("NO_VIF", "Scoreboard requires virtual interface to monitor pins.");
        end
    endfunction

    //connect phase
    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        apb_export.connect(apb_fifo.analysis_export);
    endfunction

    //run phase
    task run_phase(uvm_phase phase);
        //initialize shadow state
        expected_pwm = 1'b0;
        sw_counter = 16'd0;

        fork
            process_apb_transactions();
            predict_time_domain_events();
            evaluate_hardware_pins();

        join_none
    endtask

    //Thread 1. Process APB Bus traffic
    task process_apb_transactions();
        apb_seq_item txn;
        forever begin
            apb_fifo.get(txn);

            if (txn_is_write) begin
                //update shadow registers based on address
                case (txn.addr)
                    32'h00: begin //CONTROL_REG
                        timer_enabled = txn.data[0];                      
                        timer_mode = txn.data[2:1];
                        if(txn.data[3]) begin
                            soft_reset_timer();
                        end
                    end
                    32'h08: begin //PERIOD_REG
                        period_val = txn.data[15:0];
                    end
                    32'h0C: begin //COMPARE_REG
                        compare_val = txn.data[15:0];
                    end
                    32'h20: begin //PRESCALER_REG
                        prescaler_val = txn.data[7:0];
                    end
                endcase
            end
            else begin
                // It is a READ: Evaluate if RTL matches our Golden State
                evaluate_apb_read(txn);
            end
        end
    endtask

    //Thread 2. Predict time-domain events based on shadow registers
    task predict_time_domain_events();
    forever begin
            @(vif.monitor_cb); // Advance time with the clock
            
            if (timer_enabled && !soft_reset) begin
                // 1. Simulate Prescaler Tick
                if (sw_prescaler_cnt == prescaler_val) begin
                    sw_prescaler_cnt = 0;
                    
                    // 2. Evaluate Compare Match
                    if (sw_counter >= compare_val && !compare_hit) begin
                        compare_hit = 1'b1;
                        if (timer_mode == 2'b10) // MODE_PWM
                            expected_pwm = ~expected_pwm;
                    end

                    // 3. Evaluate Overflow
                    if (sw_counter >= period_val) begin
                        sw_counter = 0;
                        compare_hit = 1'b0;
                        if (timer_mode == 2'b00) // MODE_ONESHOT
                            timer_enabled = 1'b0; // Auto-disable
                    end else begin
                        sw_counter++;
                    end
                end else begin
                    sw_prescaler_cnt++;
                end
            end
        end
    endtask

    //Thread 3. Evaluate the actual hardware pins against our expected state
    task evaluate_hardware_pins();
        forever begin
            @(vif.monitor_cb);
            // Check if the physical PWM pin matches our predicted state
            if (vif.pwm_out !== expected_pwm) begin
                `uvm_error("PWM_MISMATCH", $sformatf("Expected PWM: %0b, Actual: %0b at sw_counter: %0d", 
                            expected_pwm, vif.pwm_out, sw_counter));
            end
        end
    endtask

    //Helper methods
    task soft_reset_timer();
        sw_counter = 0;
        sw_prescaler_cnt = 0;
        compare_hit = 0;
        expected_pwm = 0;
        soft_reset = 1'b1;
        @(vif.monitor_cb); // Reset lasts 1 cycle
        soft_reset = 1'b0;
    endtask

    task evaluate_apb_read(apb_seq_item txn);
        // Compare the txn.data (what the RTL returned) against our shadow registers.
        // Example: If reading COUNTER_REG, does txn.data == sw_counter?
        if (txn.addr == 32'h10) begin
            if (txn.data[15:0] !== sw_counter) begin
                `uvm_error("READ_MISMATCH", $sformatf("Counter read error. Expected: %0d, Actual: %0d", sw_counter, txn.data[15:0]));
            end
        end
    endtask

endclass

