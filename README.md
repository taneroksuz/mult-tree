# Tree Multiplier Generator for VHDL and SystemVerilog

This tool generates **Wallace** and **Dadda** tree multiplier in hardware description language **VHDL** and **SystemVerilog**.

## Directory Structure

| Directory     | Content                                               |
| ------------- | ----------------------------------------------------- |
| **generator** | C++ generator of the Wallace and Dadda tree           |
| **rtl**       | hand written design files in **vhdl** and **verilog** |
| **tb**        | testbenches in **vhdl** and **verilog**               |
| **scripts**   | installation scripts of the simulation tools          |
| **build**     | generated files, created by `make` and ignored by git |

## Tools

The installation scripts of necessary tools are located in directory **scripts**. These scripts need **root** permission in order to install packages and tools for simulation.

```console
make tool
```

## Design Files

The generated tree multipliers are located in **build/gen/NxM**. Each simulation runs in its own directory **build/sim/&lt;target&gt;**, which also holds the waveform and the log **sim.log**.

## Options

| Variable      | Default                  | Description                      |
| ------------- | ------------------------ | -------------------------------- |
| **N**         | 32                       | width of the first input vector  |
| **M**         | 64                       | width of the second input vector |
| **MAXTIME**   | 1000                     | simulation time in ps            |
| **SEED**      | current time             | seed of the random test vectors  |
| **V**         | 0                        | 1 shows the full commands        |
| **NVC**       | /usr/local/bin/nvc       | VHDL simulator                   |
| **VERILATOR** | /usr/local/bin/verilator | SystemVerilog simulator          |

A simulation exits with an error if any test vector fails.

## Multiplication

### Dadda Tree

#### SystemVerilog

```console
make verilog-dadda N=32 M=64 MAXTIME=1000
```

#### VHDL

```console
make vhdl-dadda N=32 M=64 MAXTIME=1000
```

### Wallace Tree

#### SystemVerilog

```console
make verilog-wallace N=32 M=64 MAXTIME=1000
```

#### VHDL

```console
make vhdl-wallace N=32 M=64 MAXTIME=1000
```

## Addition

#### SystemVerilog

```console
make verilog-add N=32 MAXTIME=1000
```

#### VHDL

```console
make vhdl-add N=32 MAXTIME=1000
```

## Subtraction

#### SystemVerilog

```console
make verilog-sub N=32 MAXTIME=1000
```

#### VHDL

```console
make vhdl-sub N=32 MAXTIME=1000
```

## All Simulations

```console
make -j check
```

## Other Targets

| Target      | Description                         |
| ----------- | ----------------------------------- |
| `generator` | build the generator only            |
| `clean`     | remove **build**                    |
| `help`      | list targets and variables, default |
