`timescale 1ns/1ps
// Dumps the first 32 output pairs (64 bits) of nr_gold_gen for 3 c_init seeds
module tb_seq_dump;
    reg clk = 0, rst_n = 0, load = 0, en = 0;
    reg [30:0] c_init = 0;
    wire ready, qpsk_i, qpsk_q;
    wire [1:0] c_bits;
    nr_gold_gen dut (.clk(clk), .rst_n(rst_n), .load(load), .c_init(c_init),
                     .en(en), .ready(ready), .c_bits(c_bits),
                     .qpsk_i(qpsk_i), .qpsk_q(qpsk_q));
    always #5 clk = ~clk;
    reg [30:0] seeds [0:2];
    integer s, k, f;
    initial begin
        seeds[0] = 31'd1; seeds[1] = 31'd12345; seeds[2] = 31'h2AAAAAAA;
        f = $fopen("results/seq_dump.txt", "w");
        repeat (4) @(posedge clk);
        rst_n = 1;
        for (s = 0; s < 3; s = s + 1) begin
            @(negedge clk); c_init = seeds[s]; load = 1;
            @(negedge clk); load = 0; en = 0;
            wait (ready === 1'b1);
            @(negedge clk); en = 1;
            $fwrite(f, "%0d ", seeds[s]);
            for (k = 0; k < 32; k = k + 1) begin
                @(posedge clk);
                $fwrite(f, "%0d%0d", c_bits[0], c_bits[1]);
            end
            @(negedge clk); en = 0;
            $fwrite(f, "\n");
        end
        $fclose(f);
        $display("seq dump written");
        $finish;
    end
endmodule
