`timescale 1ns/1ps
module tb_nr_gold_gen;
    reg clk = 0, rst_n = 0, load = 0, en = 0;
    reg [30:0] c_init = 0;
    wire ready, qpsk_i, qpsk_q;
    wire [1:0] c_bits;

    nr_gold_gen dut (.clk(clk), .rst_n(rst_n), .load(load), .c_init(c_init),
                     .en(en), .ready(ready), .c_bits(c_bits),
                     .qpsk_i(qpsk_i), .qpsk_q(qpsk_q));

    reg  [6:0]  slot; reg [3:0] sym; reg [15:0] nid; reg nscid;
    wire [30:0] dmrs_ci;
    nr_dmrs_cinit u_ci (.slot(slot), .sym(sym), .nid(nid), .nscid(nscid), .c_init(dmrs_ci));

    always #5 clk = ~clk;

    // ---- reference model: straight from the spec, 1 bit per step ----
    reg [30:0] r1, r2;
    reg [1:0]  exp_pair;
    task ref_step;
        reg f1, f2;
        begin
            f1 = r1[3] ^ r1[0];
            f2 = r2[3] ^ r2[2] ^ r2[1] ^ r2[0];
            r1 = {f1, r1[30:1]};
            r2 = {f2, r2[30:1]};
        end
    endtask
    task ref_load(input [30:0] ci);
        integer i;
        begin
            r1 = 31'd1; r2 = ci;
            for (i = 0; i < 1600; i = i + 1) ref_step;   // Nc = 1600
        end
    endtask
    task ref_pair;
        begin
            exp_pair[0] = r1[0] ^ r2[0]; ref_step;
            exp_pair[1] = r1[0] ^ r2[0]; ref_step;
        end
    endtask

    localparam NCASE = 6, NCYC = 512;
    reg [30:0] cases [0:NCASE-1];
    integer errors, checked, k, idx, guard, j;
    reg [63:0] t;
    reg [30:0] exp_ci;

    initial begin
        $dumpfile("tb_nr_gold_gen.vcd");
        $dumpvars(0, tb_nr_gold_gen);
        cases[0] = 31'd1;          cases[1] = 31'h7FFFFFFF; cases[2] = 31'h12345678;
        cases[3] = 31'h00010000;   cases[4] = 31'h2AAAAAAA; cases[5] = 31'h5A5A5A5A;
        errors = 0; checked = 0;

        // ---- DM-RS c_init vs. the formula in 38.211 7.4.1.1.1 ----
        for (j = 0; j < 300; j = j + 1) begin
            slot = $urandom_range(0, 79);  sym = $urandom_range(0, 13);
            nid  = $urandom_range(0, 65535); nscid = $urandom_range(0, 1);
            #1;
            t = (64'd1 << 17) * (14*slot + sym + 1) * (2*nid + 1) + 2*nid + nscid;
            exp_ci = t & 64'h7FFFFFFF;
            if (dmrs_ci !== exp_ci) begin
                errors = errors + 1;
                $display("DMRS MISMATCH slot=%0d l=%0d nid=%0d scid=%0d got %h exp %h",
                         slot, sym, nid, nscid, dmrs_ci, exp_ci);
            end
        end

        // ---- Gold generator ----
        repeat (4) @(posedge clk);
        rst_n = 1;
        for (k = 0; k < NCASE; k = k + 1) begin
            if (k == 2) begin                         // reload in the middle of warm-up
                @(negedge clk); c_init = 31'h07ABCDEF; load = 1;
                @(negedge clk); load = 0;
                repeat (100) @(posedge clk);
            end
            @(negedge clk); c_init = cases[k]; load = 1; ref_load(cases[k]);
            @(negedge clk); load = 0; en = 0;
            idx = 0; guard = 0;
            while (idx < NCYC && guard < 3000) begin
                @(negedge clk);
                en = (k == 0) ? 1'b1 : $random;       // case 0: full rate, others: random stalls
                @(posedge clk);
                guard = guard + 1;
                if (ready && en) begin
                    ref_pair;
                    if (c_bits !== exp_pair || qpsk_i !== exp_pair[0] || qpsk_q !== exp_pair[1]) begin
                        errors = errors + 1;
                        if (errors < 10)
                            $display("MISMATCH case %0d idx %0d: got %b exp %b", k, idx, c_bits, exp_pair);
                    end
                    checked = checked + 1;
                    idx = idx + 1;
                end
            end
            if (idx < NCYC) begin errors = errors + 1; $display("TIMEOUT case %0d", k); end
        end
        en = 0;
        @(negedge clk); load = 1; @(negedge clk); load = 0;
        @(posedge clk);
        if (ready !== 1'b0) begin errors = errors + 1; $display("ready not cleared by load"); end

        if (errors == 0) $display("PASS: %0d output pairs and 300 DM-RS c_init values checked, 0 errors", checked);
        else             $display("FAIL: %0d errors", errors);
        $finish;
    end
endmodule
