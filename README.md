# Verilog RTL Design and Verification

This repository contains the work from my one-month internship at **LogicTronix** on **Verilog RTL Design and Verification**, under the supervision of **Krishna Gaihre**.

Each design has its own folder, with synthesizable source in `rtl/` and testbenches in `tb/`. The repository is a work in progress, and more designs will be added.

## Designs

| Folder | Design | Verification |
| --- | --- | --- |
| [`i2c/`](i2c) | I2C slave with a 7-bit address, multi-byte read and write, and repeated START | Self-checking testbench |
| [`spi/`](spi) | 8-bit SPI slave supporting modes 0 to 3 | Directed testbench, checked from printed output and waveforms |
| [`rv32i/`](rv32i) | Single-cycle RISC-V processor based on the RV32I instruction set | Directed ALU testbench, and a short program run on the full core |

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

The I2C, SPI and ALU testbenches also write a `.vcd` file, which can be opened in [GTKWave](https://gtkwave.sourceforge.net/).
