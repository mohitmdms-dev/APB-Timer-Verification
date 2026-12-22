class apb_seq_item extends uvm_sequence_item;

// Randomized Request Fields
    rand bit [7:0]  addr;
    rand bit [2:0]  prot;
    rand bit        is_write;
    rand bit [31:0] data;
    rand bit [3:0]  strb;

// Response Field (driven by dut)
    bit             slverr;

    `uvm_object_utils(apb_seq_item)

    // 1. Address Alignment Constraint
    constraint c_addr_align { addr[1:0] == 2'b00; }

    // 2. Address Range Constraint
    constraint c_addr_range {
        addr dist { [8'h00 : 8'h28] :/ 90,
                    [8'h2C : 8'hFC] :/ 10 };
    }

    // 3. Strobe Constraint
    constraint c_strb { if (!is_write) strb == 4'b0000; }

    // 4. Default Privilege/Security Constraint
    constraint c_default_prot { soft prot == 3'b001; }

    function new(string name = "apb_seq_item");
        super.new(name);
    endfunction

    virtual function void do_copy(uvm_object rhs);
        apb_seq_item rhs_txn;
        if (!$cast(rhs_txn, rhs))
            `uvm_fatal("DO_COPY", "Failed to cast rhs to apb_seq_item")
        super.do_copy(rhs);
        addr     = rhs_txn.addr;
        prot     = rhs_txn.prot;
        is_write = rhs_txn.is_write;
        data     = rhs_txn.data;
        strb     = rhs_txn.strb;
        slverr   = rhs_txn.slverr;
    endfunction

    virtual function bit do_compare(uvm_object rhs, uvm_comparer comparer);
        apb_seq_item rhs_txn;
        if (!$cast(rhs_txn, rhs)) return 0;
        return super.do_compare(rhs, comparer) &&
               (addr     == rhs_txn.addr)      &&
               (prot     == rhs_txn.prot)      &&
               (is_write == rhs_txn.is_write)  &&
               (data     == rhs_txn.data)      &&
               (strb     == rhs_txn.strb)      &&
               (slverr   == rhs_txn.slverr);
    endfunction

    virtual function string convert2string();
        return $sformatf("%s ADDR=0x%02h DATA=0x%08h STRB=%04b PROT=%03b ERR=%0b",
                         is_write ? "WRITE" : "READ ", addr, data, strb, prot, slverr);
    endfunction

endclass
