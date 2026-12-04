// 1bitSDR port for Sipeed Tang Nano 9K (GW1NR-LV9QN88PC6/I5)
// RF front-end topology is retained from the original 1bitSDR design.
module top (
    input  wire       clk,          // 27 MHz oscillator, package pin 52
    input  wire       rst_n,        // S1, active low, package pin 4
    input  wire       uart_rx,      // USB-UART bridge -> FPGA, package pin 19
    output wire       uart_tx,      // FPGA -> USB-UART bridge, package pin 18
    input  wire       rf_p,         // J5-11, package pin 33 (IOB23A)
    input  wire       rf_n,         // J5-12, package pin 34 (IOB23B)
    output wire       rf_feedback,  // J5-7, package pin 28
    output wire       audio_pwm,    // J5-9, package pin 30
    output wire [5:0] led_n         // LEDs, active low
);
    wire sys_clk, pll_lock;
    wire reset = (~rst_n) | (~pll_lock);

    Gowin_rPLL_81MHz u_pll (
        .clkin(clk), .reset(~rst_n), .clkout(sys_clk), .lock(pll_lock)
    );

    wire rf_bit;
    // TLVDS_IBUF　
    ELVDS_IBUF u_rf_ibuf (.I(rf_p), .IB(rf_n), .O(rf_bit));

    // UART is used for receive-frequency and CIC gain commands.
    assign uart_tx = 1'b1;
    wire [7:0] rx_byte;
    wire rx_dv;
    uart_rx #(.CLKS_PER_BIT(703)) u_uart_rx (
        .osc_clk(sys_clk), .i_Rx_Serial(uart_rx), .o_Rx_DV(rx_dv), .o_Rx_Byte(rx_byte)
    );

    // NCO words for 81 MHz: phase_inc = round(f * 2^64 / 81 MHz).
    // Default 567 kHz. All frequency commands are constrained to 530-1700 kHz.
    localparam [63:0] WORD_530K = 64'h01ACD0D86E3CEF30;
    localparam [63:0] WORD_567K = 64'h01CAC083126E9790;
    localparam [63:0] WORD_540K = 64'h01B4E81B4E81B4F0;
    localparam [63:0] WORD_900K = 64'h02D82D82D82D82E0;
    localparam [63:0] WORD_1700K= 64'h055F7268EDAB4C80;
    localparam [63:0] STEP_9K   = 64'h0007482296A44B8C;
    localparam [63:0] STEP_1K   = 64'h0000CF2049A07A2C;
    localparam [63:0] STEP_100  = 64'h000014B66DC33F6B;
    reg [63:0] phase_inc;
    reg [7:0] cic_gain;

    always @(posedge sys_clk) begin
        if (reset) begin
            phase_inc <= WORD_567K;
            cic_gain <= 8'd3;
        end else if (rx_dv) begin
            case (rx_byte)
                8'h30: cic_gain <= 0;
                8'h31: cic_gain <= 1;
                8'h32: cic_gain <= 2;
                8'h33: cic_gain <= 3;
                8'h61: phase_inc <= WORD_900K; // a: 900 kHz
                8'h62: phase_inc <= WORD_540K; // b: 540 kHz
                8'h73: phase_inc <= WORD_567K; // s: 567 kHz
                8'h6E: if (phase_inc > WORD_530K + STEP_9K) phase_inc <= phase_inc - STEP_9K; // n: -9 kHz
                8'h6D: if (phase_inc < WORD_1700K - STEP_9K) phase_inc <= phase_inc + STEP_9K; // m: +9 kHz
                8'h6F: if (phase_inc > WORD_530K + STEP_100) phase_inc <= phase_inc - STEP_100; // o: -100 Hz
                8'h70: if (phase_inc < WORD_1700K - STEP_100) phase_inc <= phase_inc + STEP_100; // p: +100 Hz
                8'h71: if (phase_inc > WORD_530K + STEP_1K) phase_inc <= phase_inc - STEP_1K; // q: -1 kHz
                8'h68: if (phase_inc < WORD_1700K - STEP_1K) phase_inc <= phase_inc + STEP_1K; // h: +1 kHz
                default: ;
            endcase
        end
    end

    wire [63:0] phase_accum;
    wire nco_sin, nco_cos;
    nco_sig u_nco (
        .clk(sys_clk), .reset(reset), .phase_inc_carr(phase_inc),
        .phase_accum(phase_accum), .sin_out(nco_sin), .cos_out(nco_cos)
    );

    wire signed [12:0] lo_sine, lo_cosine;
    SinCos u_sincos (
        .Clock(sys_clk), .ClkEn(1'b1), .Reset(reset),
        .Theta(phase_accum[63:56]), .Sine(lo_sine), .Cosine(lo_cosine)
    );

    wire signed [11:0] mix_i, mix_q;
    wire signed [11:0] cic_i, cic_q;
    wire cic_clk_i, cic_clk_q;
    Mixer u_mixer (
        .clk(sys_clk), .RFIn(rf_bit), .sin_in(lo_sine[12:1]), .cos_in(lo_cosine[12:1]),
        .RFOut(rf_feedback), .MixerOutSin(mix_i), .MixerOutCos(mix_q)
    );

    CIC #(.width(72), .decimation_ratio(4096)) u_cic_i (
        .clk(sys_clk), .reset(reset), .Gain(cic_gain), .d_in(mix_i), .d_out(cic_i), .d_clk(cic_clk_i)
    );
    CIC #(.width(72), .decimation_ratio(4096)) u_cic_q (
        .clk(sys_clk), .reset(reset), .Gain(cic_gain), .d_in(mix_q), .d_out(cic_q), .d_clk(cic_clk_q)
    );

    wire [11:0] demod;
    AMDemodulator u_am_demod (.clk(cic_clk_i), .I_in(cic_i), .Q_in(cic_q), .d_out(demod));
    PWM u_pwm (.clk(sys_clk), .DataIn(demod), .PWMOut(audio_pwm));
    // assign led_n = ~cic_i[11:6];
    assign led_n = rx_byte[5:0];
endmodule
