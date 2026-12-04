# 1bitSDR for Sipeed Tang Nano 9K

MachXO2 FPGA向けに開発された [1bitSDR](https://github.com/alberto-grl/1bitSDR) を、Sipeed Tang Nano 9K（Gowin GW1NR-9C）に移植したプロジェクトです。

AMラジオ放送の受信を目的としたFPGAベースのSDR（Software Defined Radio）です。

## Hardware

- FPGA board: Sipeed Tang Nano 9K
- FPGA device: GW1NR-LV9QN88PC6/I5 (GW1NR-9C)
- Main clock: 27 MHz
- Internal system clock: 81 MHz (PLL)
- RF input: Differential input
- Audio output: PWM

## Features

- AM broadcast band reception
- NCO-based frequency tuning
- Quadrature mixing (I/Q)
- CIC decimation filter
- AM envelope detection
- PWM audio output
- UART-based frequency and CIC gain control

Default receive frequency is **567 kHz(NHK Sapporo)**. 

## Project structure

```text
TangNano9K_1bitSDR/
├── TangNano9K_1bitSDR.gprj
├── README.md
├── constraints/
│   ├── top.cst
│   └── top.sdc
└── src/
    ├── top.v
    ├── Gowin_rPLL_81MHz.v
    ├── NCO.v
    ├── SinCos.v
    ├── Mixer.v
    ├── CIC.v
    ├── AMDemod.v
    ├── PWM.v
    ├── UartRX.v
    ├── integer_multiplier/* - IP Core 'MULT'
    ├── integer_multiplier.v
    └── integer_multiplier_wrap.v
```

`Multiplier.v` is the Gowin Integer Multiplier IP wrapper or generated module required by `AMDemod.v`. The project uses two multiplier instances.

## Signal processing

The receiver consists of the following processing stages:

1. Differential RF input
2. RF feedback and quadrature mixer
3. I/Q signal generation
4. CIC decimation filters
5. AM envelope detection
6. PWM audio output

The NCO generates the local oscillator signals used by the quadrature mixer. The receive frequency is controlled by a 64-bit phase accumulator.

The CIC decimation ratio is 4096.

## Pin assignment

The following table shows the FPGA package pin assignments for Tang Nano 9K.

| Signal | FPGA pin | Board connection |
|---|---:|---|
| `clk` | 52 | 27 MHz oscillator |
| `rst_n` | 4 | User button, active low |
| `uart_tx` | 17 | USB-UART bridge |
| `uart_rx` | 18 | USB-UART bridge |
| `rf_p` | 33 | J5-11 |
| `rf_n` | 34 | J5-12 |
| `rf_feedback` | 28 | J5-7 |
| `audio_pwm` | 30 | J5-9 |
| `led_n[0]` | 11 | LED1 |
| `led_n[1]` | 12 | LED2 |
| `led_n[2]` | 14 | LED3 |
| `led_n[3]` | 15 | LED4 |
| `led_n[4]` | 16 | LED5 |
| `led_n[5]` | 17 | LED6 |

The RF input uses a differential I/O pair. In the Gowin constraints, configure the RF input pins with the `LVDS25E` I/O standard.

The `rf_feedback` and `audio_pwm` outputs are assigned to 1.8 V I/O bank pins. Check the electrical interface and voltage levels before connecting external circuits.

### RF front-end

The RF front-end follows the topology of the original 1bitSDR project.

The differential RF signal is connected to `rf_p` and `rf_n`. The FPGA feedback output is available at `rf_feedback`.

**Important:** Check the RF front-end bias, signal amplitude, common-mode voltage, and differential termination before connecting the circuit to the FPGA.

## Clock configuration

| Item | Value |
|---|---:|
| Board oscillator | 27 MHz |
| PLL output | 81 MHz |
| UART baud rate | 115200 bps |
| UART format | 8N1 |
| CIC decimation ratio | 4096 |
| Default receive frequency | 567 kHz |

The NCO tuning word is calculated as:

```text
phase_inc = round(frequency × 2^64 / 81,000,000)
```

The RTL limits the tuning range to approximately 530 kHz – 1.7 MHz.

## UART commands

Connect to the onboard USB-UART interface using 115200 bps, 8N1.

| Key | Function |
|---|---|
| `s` | Set frequency to 567 kHz |
| `a` | Set frequency to 900 kHz |
| `b` | Set frequency to 540 kHz |
| `n` | Decrease frequency by 9 kHz |
| `m` | Increase frequency by 9 kHz |
| `q` | Decrease frequency by 1 kHz |
| `h` | Increase frequency by 1 kHz |
| `o` | Decrease frequency by 100 Hz |
| `p` | Increase frequency by 100 Hz |
| `0` – `3` | Set CIC gain shift |

The UART interface currently receives commands only. `uart_tx` is held at logic high; command echo and status output are not implemented.

## Gowin IDE

1. Open `TangNano9K_1bitSDR.gprj` in Gowin IDE.
2. Confirm the target device is `GW1NR-LV9QN88PC6/I5`.
3. Confirm that the Gowin Integer Multiplier IP required by `AMDemod.v` is included.
4. Check the RF differential input I/O standard (`LVDS25E`) in `top.cst`.
5. Run Synthesis.
6. Run Place & Route.
7. Generate the bitstream and program the Tang Nano 9K.

The project has successfully passed synthesis and Place & Route after configuring the RF differential input pair as `LVDS25E`.

## Current status

The following functions have been confirmed on the Tang Nano 9K:

- FPGA configuration and operation
- UART frequency control
- RF differential input
- AM reception
- Audio output through PWM

AM radio audio playback has been confirmed. However, the reproduced audio currently exhibits a vibrato-like fluctuation. Investigation of the NCO, CIC decimation, AM demodulator, multiplier timing, and audio output stages is ongoing.

This project should therefore be considered a working port under development rather than a fully validated receiver.

## Acknowledgements

This project is based on the original 1bitSDR design by [alberto-grl](https://github.com/alberto-grl/1bitSDR).

Thanks to the original author for making the design available.

## License

Please refer to the original project's license and retain the original copyright and license notices when redistributing modified source code.