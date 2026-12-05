// 5G NR Gold sequence generator (3GPP TS 38.211, 5.2.1), Nc = 1600
//  c(n)     = (x1(n+Nc) + x2(n+Nc)) mod 2
//  x1(n+31) = (x1(n+3) + x1(n)) mod 2                       x1 init = 1,0,...,0
//  x2(n+31) = (x2(n+3)+x2(n+2)+x2(n+1)+x2(n)) mod 2         x2 init = c_init
// Two 31-bit LFSRs, unrolled x2 -> 2 sequence bits per clock (one QPSK symbol).
// After 'load' the LFSRs run 800 clocks (= 1600 positions), then 'ready' = 1.
module nr_gold_gen (
    input  wire        clk,
    input  wire        rst_n,      // async, active low
    input  wire        load,       // 1-clk pulse: (re)start with c_init
    input  wire [30:0] c_init,
    input  wire        en,         // consume next pair when ready
    output wire        ready,
    output wire [1:0]  c_bits,     // {c(2m+1), c(2m)}
    output wire        qpsk_i,     // sign bit of I (1 = negative)
    output wire        qpsk_q      // sign bit of Q
);
    localparam [9:0] WARM_CLKS = 10'd800;

    reg [30:0] x1, x2;
    reg [9:0]  cnt;
    reg        warm, rdy;

    // state[i] = x(n+i); advance by two positions
    wire [30:0] x1_n = { x1[4]^x1[1], x1[3]^x1[0], x1[30:2] };
    wire [30:0] x2_n = { x2[4]^x2[3]^x2[2]^x2[1],
                         x2[3]^x2[2]^x2[1]^x2[0],
                         x2[30:2] };

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            x1 <= 31'd1; x2 <= 31'd0; cnt <= 10'd0; warm <= 1'b0; rdy <= 1'b0;
        end else if (load) begin
            x1 <= 31'd1; x2 <= c_init; cnt <= WARM_CLKS; warm <= 1'b1; rdy <= 1'b0;
        end else if (warm) begin
            x1 <= x1_n; x2 <= x2_n; cnt <= cnt - 10'd1;
            if (cnt == 10'd1) begin warm <= 1'b0; rdy <= 1'b1; end
        end else if (rdy && en) begin
            x1 <= x1_n; x2 <= x2_n;
        end
    end

    assign c_bits = x1[1:0] ^ x2[1:0];
    assign ready  = rdy;
    assign qpsk_i = c_bits[0];
    assign qpsk_q = c_bits[1];
endmodule
