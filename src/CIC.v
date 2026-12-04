// Five-stage CIC decimator, differential delay = 1.
// The output strobe is delayed until d_out has become stable.
module CIC #(parameter width = 72, parameter decimation_ratio = 4096) (
    input wire clk,
    input wire reset,
    input wire [7:0] Gain,
    input wire signed [11:0] d_in,
    output reg signed [11:0] d_out,
    output reg d_clk
);
    reg signed [width-1:0] i1, i2, i3, i4, i5;
    reg signed [width-1:0] sample_hold;
    reg signed [width-1:0] c1, c2, c3, c4, c5;
    reg signed [width-1:0] z1, z2, z3, z4, z5;
    reg [15:0] count;
    reg v_comb;
    reg [5:0] valid_pipe;

    always @(posedge clk) begin
        if (reset) begin
            i1 <= 0; i2 <= 0; i3 <= 0; i4 <= 0; i5 <= 0;
            sample_hold <= 0;
            count <= 0;
            v_comb <= 0;
            valid_pipe <= 0;
        end else begin
            i1 <= i1 + d_in;
            i2 <= i2 + i1;
            i3 <= i3 + i2;
            i4 <= i4 + i3;
            i5 <= i5 + i4;

            if (count == decimation_ratio - 1) begin
                count <= 0;
                sample_hold <= i5;
                v_comb <= 1;
            end else begin
                count <= count + 1'b1;
                v_comb <= 0;
            end

            valid_pipe <= {valid_pipe[4:0], v_comb};
        end
    end

    always @(posedge clk) begin
        if (reset) begin
            c1 <= 0; c2 <= 0; c3 <= 0; c4 <= 0; c5 <= 0;
            z1 <= 0; z2 <= 0; z3 <= 0; z4 <= 0; z5 <= 0;
            d_out <= 0;
            d_clk <= 0;
        end else begin
            d_clk <= valid_pipe[5];
            if (v_comb) begin
                c1 <= sample_hold - z1; z1 <= sample_hold;
                c2 <= c1 - z2;         z2 <= c1;
                c3 <= c2 - z3;         z3 <= c2;
                c4 <= c3 - z4;         z4 <= c3;
                c5 <= c4 - z5;         z5 <= c4;
                d_out <= c5 >>> (width - 12 - Gain);
            end
        end
    end
endmodule
