# Sibiraj M · RTL Design & Verification

M.E. VLSI Design at Government College of Technology, Coimbatore · [LinkedIn](https://www.linkedin.com/in/sibirajmuhunthan/)

I write Verilog RTL and SystemVerilog testbenches. My projects explore how to check data transfers across hardware interfaces and how to catch errors with a scoreboard. I'm interested in RTL design, design verification and FPGA roles.

## Selected work

| Project | What to look for | Evidence |
| --- | --- | --- |
| [SystemVerilog verification](https://github.com/Sibiraj-M/SystemVerilog-Verification) | Trace randomized inputs from generator to driver, then follow sampled outputs from monitor to scoreboard. | [Scoreboard](https://github.com/Sibiraj-M/SystemVerilog-Verification/blob/main/01.Half_Adder/07.Scoreboard.sv) · [Simulation transcript](https://github.com/Sibiraj-M/SystemVerilog-Verification/blob/main/01.Half_Adder/11.Output) |
| [AMBA APB](https://github.com/Sibiraj-M/Protocol/tree/main/01.APB) | Follow a 32-bit transfer through setup and access. Check the address and data against the testbench tasks. | [Waveform](https://github.com/Sibiraj-M/Protocol/blob/main/01.APB/OUTPUT_WAVEFORM.png) · [Stimulus](https://github.com/Sibiraj-M/Protocol/blob/main/01.APB/04.Testbench.v) |
| [I²C](https://github.com/Sibiraj-M/Protocol/tree/main/03.I2c) | Inspect the acknowledgement on the ninth clock pulse during write and read transactions. | [Testbench](https://github.com/Sibiraj-M/Protocol/blob/main/03.I2c/04.tb.sv) · [Recorded handshakes](https://github.com/Sibiraj-M/Protocol/blob/main/03.I2c/output.txt) |
| [UART loopback](https://github.com/Sibiraj-M/Protocol/tree/main/02.UART) | Follow bytes `0x41` and `0x55` from parallel input through a serial link and back to parallel output. | [TX/RX wiring](https://github.com/Sibiraj-M/Protocol/blob/main/02.UART/UART_top.v) · [Testbench](https://github.com/Sibiraj-M/Protocol/blob/main/02.UART/UART_tb.v) |

## What did the half-adder test actually cover?

The scoreboard checks `sum = a ^ b` and `carry = a & b` independently. I use the input pairs in the saved transcript to distinguish the number of checks from the number of unique cases.

| Inputs A, B | Expected sum | Expected carry | Passing checks in the log |
| --- | ---: | ---: | ---: |
| 0, 0 | 0 | 0 | 1 |
| 0, 1 | 1 | 0 | 2 |
| 1, 0 | 1 | 0 | 1 |
| 1, 1 | 0 | 1 | 1 |

All four binary input pairs appeared in this five-check run. The [generator](https://github.com/Sibiraj-M/SystemVerilog-Verification/blob/main/01.Half_Adder/04.Generator.sv) randomizes each pair, so another run may miss a case.

## More examples

- [Verilog RTL](https://github.com/Sibiraj-M/VERILOG) — compare explicit and generated four-bit ripple-carry adders.
- [SystemVerilog](https://github.com/Sibiraj-M/SystemVerilog) — explore object copying, inheritance and virtual methods.
- [HDLBits](https://github.com/Sibiraj-M/HDL_BITS) — browse exercises on vectors, arithmetic and sequential logic.
