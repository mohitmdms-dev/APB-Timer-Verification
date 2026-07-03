class apb_seq_item extends uvm_sequence_item;


// Randomized Request Fields
    rand logic [31:0] addr;
    rand logic [2:0]  prot;
    rand logic    is_write;
    rand logic [31:0] data;
    rand logic [3:0]  strb;

// Non-randomized Response Fields (driven by dut)  
    logic [31:0] slverr;  

//Factory Registration    
    `uvm_object_utils(apb_seq_item)

//Constraints

// 1. Address Alignment Constraint
    // APB4 requires 32-bit data to be word-aligned (bottom 2 bits are 0)
    constraint c_addr_align {
        addr[1:0] == 2'b00;
    }

// 2. Address Range Constraint
// Keep addresses within our implemented register map (0x00 to 0x28)
// plus a few out-of-bounds addresses to test PSLVERR generation
    constraint c_addr_range {
        addr inside {[32'h00 : 32'h28], 32'hFF}; 
    }

// 3. Strobe Constraint
// If it is a read, strobes MUST be 0. If it is a write, randomize them
    constraint c_strb_logic {
        if (!is_write) {
            strb == 4'b0000;
        }
    }

// 4. Default Privilege/Security Constraint (Can be overridden by tests)
// Bias towards valid privileged and secure accesses (PPROT[0]=1, PPROT[1]=0)
// to ensure we can hit the CFG_REG most of the time
    constraint c_default_prot {
        soft prot == 3'b001; 
    }

//constructor
    function new(string name = "apb_seq_item");
        super.new(name);
    endfunction

//Manual methods(replaces uvm_field macros)

//copy method
    virtual function void do_copy(uvm_object rhs);
        apb_seq_item rhs_txn;

        if (!$cast(rhs_txn, rhs)) begin
            `uvm_fatal("DO_COPY", "Failed to cast rhs to apb_seq_item");
        end
        this.addr = rhs_txn.addr;
        this.prot = rhs_txn.prot;
        this.is_write = rhs_txn.is_write;
        this.data = rhs_txn.data;
        this.strb = rhs_txn.strb;
        this.slverr = rhs_txn.slverr;
    endfunction

//compare method
    virtual function bit do_compare(uvm_object rhs, uvm_comparer comparer);
        apb_seq_item rhs_txn;
        bit match = 1;

        if (!$cast(rhs_txn, rhs)) return 0;

        match &= super.do_compare(rhs,comparer);
        match &= (this.addr == rhs_txn.addr);
        match &= (this.prot == rhs_txn.prot);
        match &= (this.is_write == rhs_txn.is_write);
        match &= (this.slverr == rhs_txn.slverr);

        // Only compare data and strobes if it is a write transaction
        if (this.is_write) begin
            match &= (this.data == rhs_txn.data);
            match &= (this.strb == rhs_txn.strb);
        end
       
       return match;
    endfunction

//convert2string method
    virtual function string convert2string();
        string s;
        s = {s, $sformatf(" | %s | ADDR: 0x%08h | DATA: 0x%08h | STRB: 4'b%04b | PROT: 3'b%03b | ERR: %0b", 
            (is_write ? "WRITE" : "READ "), addr, data, strb, prot, slverr)};
        return s;
    endfunction

endclass
