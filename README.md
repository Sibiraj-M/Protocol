# APB, UART and I²C in RTL

[Sibiraj M · RTL & Verification Portfolio](https://github.com/Sibiraj-M/Protocol/blob/main/PORTFOLIO.md) · [LinkedIn](https://www.linkedin.com/in/sibirajmuhunthan/)

Three small designs explore how data moves between hardware blocks. Start with the [APB waveform](01.APB/OUTPUT_WAVEFORM.png) to see the bus signals, or follow a byte through the [UART loopback](02.UART/UART_top.v).

| Design | Test stimulus | What to inspect |
| --- | --- | --- |
| [APB](01.APB) · Verilog | [Write and read tasks](01.APB/04.Testbench.v) exercise addresses `0xAA` through `0xAF`. | Compare the setup and access phases, then check the read data against the written word. |
| [UART](02.UART) · Verilog | [Testbench](02.UART/UART_tb.v) sends `0x41` and `0x55` through the transmitter and receiver. | Follow the internal serial line `tx_temp`, then compare `data_out` with the input when `rdy` rises. |
| [I²C](03.I2c) · SystemVerilog | [Testbench](03.I2c/04.tb.sv) runs five write/read cycles. | Inspect SDA during the acknowledgement bits in the [simulation log](03.I2c/result.txt). |

## Reproduce the checks

From the repository root, use Bash, Verilator 5.054, Make and a C++ compiler.

```bash
bash run.sh
```

The [runner](run.sh) prints the temporary build directory. Each top module has its own subdirectory with a result log and VCD waveform. A data mismatch, timeout or missing PASS line fails the run.

| Test | Passing result | Scope |
| --- | --- | --- |
| APB | [6 readbacks](01.APB/05.Output) | Six distinct addresses with fixed transaction spacing |
| UART | [2 received bytes](02.UART/result.txt) | Internal loopback at the default clock settings |
| I²C | [5 write/read pairs](03.I2c/result.txt) | One slave address, 10 address acknowledgements, write ACK errors and byte comparisons |

## Debugging the I²C write acknowledgement

An early run stored the expected byte but raised the master's ACK error. The slave went idle immediately after pulling SDA low. That released the line before the master sampled it. The [slave state machine](03.I2c/03.i2c_slave.sv) now holds SDA low through the ninth clock high period and releases it on the falling edge. The [testbench](03.I2c/04.tb.sv) checks the error flag and the transferred byte independently of the address ACK count.

The [older I²C transcript](03.I2c/output.txt) and APB screenshot are historical artifacts. The links in the results table point to fresh runs. These directed examples leave wait-state stress, UART framing errors and multi-device arbitration untested.

[More verification examples](https://github.com/Sibiraj-M/SystemVerilog-Verification)

