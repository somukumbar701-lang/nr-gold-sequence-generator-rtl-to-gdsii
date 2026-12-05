// c_init = (2^17 (14 n_s + l + 1)(2 N_ID + 1) + 2 N_ID + n_SCID) mod 2^31
// Only the low 14 bits of A*B survive the mod; 2*N_ID+n_SCID < 2^17 -> concatenation.
module nr_dmrs_cinit (
    input  wire [6:0]  slot,    // 0..79
    input  wire [3:0]  sym,     // 0..13
    input  wire [15:0] nid,
    input  wire        nscid,
    output wire [30:0] c_init
);
    wire [13:0] a = (slot * 4'd14) + sym + 14'd1;
    wire [13:0] b = {nid[12:0], 1'b1};
    wire [13:0] p = a * b;
    assign c_init = {p, nid, nscid};
endmodule
