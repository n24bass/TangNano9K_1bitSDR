// 64-bit phase accumulator NCO. Frequency = phase_inc * Fclk / 2^64.
module nco_sig (
    input wire clk,
    input wire reset,
    input wire [63:0] phase_inc_carr,
    output reg [63:0] phase_accum,
    output wire sin_out,
    output wire cos_out
);
    assign sin_out = ~phase_accum[63];
    assign cos_out = ~(phase_accum[63] ^ phase_accum[62]);
    always @(posedge clk) begin
        if (reset) phase_accum <= 64'd0;
        else       phase_accum <= phase_accum + phase_inc_carr;
    end
endmodule
