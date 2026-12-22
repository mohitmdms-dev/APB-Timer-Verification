class apb_scoreboard extends uvm_scoreboard;

    `uvm_component_utils(apb_scoreboard)

    //analysis export and fifo
    uvm_analysis_export   #(apb_seq_item) apb_export;
    uvm_tlm_analysis_fifo #(apb_seq_item) apb_fifo;

    //shadow registers
    bit [15:0] period    = 16'd100;
    bit [15:0] compare   = 16'd50;
    bit [3:0]  irq_en    = 4'h0;
    bit [31:0] scratch   = 32'h0;
    bit [7:0]  prescaler = 8'h0;
    bit [31:0] cfg       = 32'h0;

    int n_checked, n_errors;

    function new(string name = "apb_scoreboard", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        apb_export = new("apb_export", this);
        apb_fifo   = new("apb_fifo", this);
    endfunction

    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        apb_export.connect(apb_fifo.analysis_export);
    endfunction

    task run_phase(uvm_phase phase);
        apb_seq_item txn;
        forever begin
            apb_fifo.get(txn);
            check_txn(txn);
        end
    endtask

    function bit [31:0] apply_strobe(bit [31:0] cur, bit [31:0] wdata, bit [3:0] strb);
        for (int i = 0; i < 4; i++)
            if (strb[i]) cur[i*8 +: 8] = wdata[i*8 +: 8];
        return cur;
    endfunction

    function bit expected_error(apb_seq_item t);
        bit [5:0] idx    = t.addr[7:2];
        bit       priv   = t.prot[0];
        bit       secure = !t.prot[1];
        return (idx > 10) || (t.addr[1:0] != 2'b00) ||
               (!priv && idx == 9) || (!secure && (idx == 9 || idx == 5));
    endfunction

    function void check_txn(apb_seq_item t);
        bit        exp_err = expected_error(t);
        bit [31:0] tmp;
        n_checked++;

        //check PSLVERR
        if (t.slverr !== exp_err) begin
            n_errors++;
            `uvm_error("SB_ERR", $sformatf("Expected PSLVERR=%0b : %s", exp_err, t.convert2string()))
        end
        if (exp_err) return;

        //write: update shadow register
        if (t.is_write) begin
            case (t.addr)
                8'h08: begin
                    tmp    = apply_strobe({16'h0, period}, t.data, t.strb);
                    period = (tmp[15:0] == 0) ? 16'd1 : tmp[15:0];
                end
                8'h0C: begin
                    tmp     = apply_strobe({16'h0, compare}, t.data, t.strb);
                    compare = tmp[15:0];
                end
                8'h14: if (t.strb[0]) irq_en    = t.data[3:0];
                8'h1C:                scratch   = apply_strobe(scratch, t.data, t.strb);
                8'h20: if (t.strb[0]) prescaler = t.data[7:0];
                8'h24: if (!cfg[16])  cfg       = apply_strobe(cfg, t.data, t.strb);
                default: ;
            endcase
        end
        //read: compare with shadow register
        else begin
            case (t.addr)
                8'h08: compare_read(t, {16'h0, period});
                8'h0C: compare_read(t, {16'h0, compare});
                8'h14: compare_read(t, {28'h0, irq_en});
                8'h1C: compare_read(t, scratch);
                8'h20: compare_read(t, {24'h0, prescaler});
                8'h24: compare_read(t, cfg);
                default: ;
            endcase
        end
    endfunction

    function void compare_read(apb_seq_item t, bit [31:0] expected);
        if (t.data !== expected) begin
            n_errors++;
            `uvm_error("SB_READ", $sformatf("Expected 0x%08h : %s", expected, t.convert2string()))
        end
    endfunction

    function void report_phase(uvm_phase phase);
        `uvm_info("SB", $sformatf("Checked %0d transfers, %0d mismatches", n_checked, n_errors), UVM_NONE)
        if (n_errors == 0 && n_checked > 0)
            `uvm_info("SB", "*** TEST PASSED ***", UVM_NONE)
        else
            `uvm_error("SB", "*** TEST FAILED ***")
    endfunction

endclass
