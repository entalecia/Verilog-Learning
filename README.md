# Verilog RTL Design and Verification

This repository contains the work from my one-month internship at **LogicTronix** on **Verilog RTL Design and Verification**, under the supervision of **Krishna Gaihre**.

Each design has its own folder, with synthesizable source in `rtl/` and testbenches in `tb/`. The repository is a work in progress, and more designs will be added.

## Designs

| Folder | Design | Verification |
| --- | --- | --- |
| [`i2c/`](i2c) | I2C slave with a 7-bit address, multi-byte read and write, and repeated START | Self-checking testbench |
| [`spi/`](spi) | 8-bit SPI slave supporting modes 0 to 3 | Directed testbench, checked from printed output and waveforms |
| [`rv32i/`](rv32i) | Single-cycle RISC-V processor based on the RV32I instruction set | Directed ALU testbench, and a short program run on the full core |
| [`impulse_filter/`](impulse_filter) | FIR and IIR low-pass filters with a 1 kHz cutoff at a 10 kHz sample rate | Self-checking testbenches |
| [`fft/`](fft) | 8-point radix-2 FFT with complex 16-bit inputs and outputs | Self-checking testbench |

### I2C slave

- Three-stage synchronizers on SCL and SDA
- Open-drain SDA, driven through an output enable in `i2c_slave_top`
- One-cycle `rx_valid` pulse for each byte received
- Tests cover a wrong address, multi-byte writes, a repeated START read, and a STOP in the middle of a byte

### SPI slave

- Clock polarity and phase selected by the `mode` input (`{CPOL, CPHA}`)
- Edges of SCLK and CS detected in the system clock domain
- Transmits a counter value that increments after each byte
- The testbench sends two bytes in each of the four modes

### RV32I processor

- Separate instruction and data memories
- Arithmetic, logic, load, store, branch, jump, LUI and AUIPC instructions
- FENCE, ECALL and EBREAK are not implemented
- `program.hex` holds the test program loaded into instruction memory

### FIR and IIR filters

Both filters take and return signed 16-bit Q1.15 samples, accept a new sample on each clock where `en` is high, and saturate the output instead of wrapping.

| | FIR (`fir.v`) | IIR (`iir.v`) |
| --- | --- | --- |
| Type | 15-tap windowed sinc (Hamming) | 2nd-order Butterworth, Direct Form I |
| Coefficients | Q1.15 | Q2.14 |
| Latency | 3 clock cycles | 1 clock cycle |
| Multipliers | 15 | 5 |

- `fir_calc.py` and `iir_calc.py` calculate the coefficients and print them as Verilog constants
- Tests cover the impulse response, DC gain, rejection of a 2.5 kHz tone, and recovery of a 500 Hz sine mixed with 2.5 kHz noise

### 8-point FFT

- Decimation-in-time structure with three pipelined stages of four butterflies (`butterfly.v`), connected in `fft8_top`
- Signed Q1.15 samples and Q2.14 twiddle factors
- All eight complex samples are applied in parallel, and a new frame is accepted on each clock where `en` is high
- Latency of 3 clock cycles, with `valid_out` marking the frame that entered with `valid_in`
- Each stage halves its result to prevent overflow, so the output is the DFT divided by 8; the butterflies also saturate instead of wrapping
- Tests cover a DC input, an impulse, and cosines at bins 1 and 2, all with real inputs and a tolerance of ±2 LSB

## Running the simulations

The commands below use [Icarus Verilog](https://github.com/steveicarus/iverilog). Run each one from the repository root.

**I2C**

```sh
cd i2c
iverilog -g2012 -o i2c.vvp rtl/*.v tb/tb_i2c_slave.v
vvp i2c.vvp
```

**SPI**

```sh
cd spi
iverilog -g2012 -o spi.vvp rtl/spi_slave.v tb/tb_spi.sv
vvp spi.vvp
```

**RV32I ALU**

```sh
cd rv32i
iverilog -g2012 -o alu.vvp rtl/alu.v tb/tb_alu.sv
vvp alu.vvp
```

**RV32I processor**

```sh
cd rv32i
iverilog -g2012 -o rv32i.vvp rtl/*.v tb/tb_top_rv32.v
vvp rv32i.vvp
```

Run the processor simulation from inside `rv32i/`, because `program.hex` is loaded from the current directory.

**FIR filter**

```sh
cd impulse_filter
iverilog -g2012 -o fir.vvp rtl/fir.v tb/tb_fir.v
vvp fir.vvp
```

**IIR filter**

```sh
cd impulse_filter
iverilog -g2012 -o iir.vvp rtl/iir.v tb/tb_iir.v
vvp iir.vvp
```

**FFT**

```sh
cd fft
iverilog -g2012 -o fft.vvp rtl/*.v tb/tb_fft.v
vvp fft.vvp
```

To print the filter coefficients, run `python fir_calc.py` or `python iir_calc.py` from inside `impulse_filter/`.

The I2C, SPI, ALU, FIR, IIR and FFT testbenches also write a `.vcd` file, which can be opened in [GTKWave](https://gtkwave.sourceforge.net/).
