# APB, UART and I²C in RTL

[Sibiraj M · RTL & Verification Portfolio](https://github.com/Sibiraj-M/Protocol/blob/main/PORTFOLIO.md) · [LinkedIn](https://www.linkedin.com/in/sibirajmuhunthan/)

Three small designs explore how data moves between hardware blocks. Start with the [APB waveform](01.APB/OUTPUT_WAVEFORM.png) to see the bus signals, or follow a byte through the [UART loopback](02.UART/UART_top.v).

| Design | Test stimulus | What to inspect |
| --- | --- | --- |
| [APB](01.APB) · Verilog | [Write and read tasks](01.APB/04.Testbench.v) exercise addresses `0xAA` through `0xAF`. | Compare the setup and access phases, then check the read data against the written word. |
| [UART](02.UART) · Verilog | [Testbench](02.UART/UART_tb.v) sends `0x41` and `0x55` through the transmitter and receiver. | Follow the internal serial line `tx_temp`, then compare `data_out` with the input when `rdy` rises. |
| [I²C](03.I2c) · SystemVerilog | [Testbench](03.I2c/04.tb.sv) runs five write/read cycles. | Inspect SDA during the acknowledgement bits in the [simulation log](03.I2c/output.txt). |

## Run the examples

Use Bash from the repository root. The APB and I²C top files include modules by shorter names. These commands create temporary copies under the expected names, leaving the original files unchanged.

### APB and UART with Icarus Verilog

```bash
work=$(mktemp -d)
cp 01.APB/02.Master_Apb.v "$work/master_apb.v"
cp 01.APB/03.Slave_Apb.v "$work/slave_apb.v"
iverilog -g2012 -I "$work" -s tb_Apb -o "$work/apb" 01.APB/01.Top_module.v 01.APB/04.Testbench.v &&
  (cd "$work" && vvp apb)
iverilog -g2012 -s uart_tb -o "$work/uart" 02.UART/*.v &&
  (cd "$work" && vvp uart)
echo "Waveform directory: $work"
```

Open `OP.vcd` for APB or `dump.vcd` for UART in GTKWave. The [saved APB transcript](01.APB/05.Output) repeats address `0x20` in the write messages, which disagrees with the current stimulus. Use the bus waveform to check the actual write addresses.

### I²C with Questa

```bash
work=$(mktemp -d)
cp 03.I2c/02.i2c_master.sv "$work/i2c_master.sv"
cp 03.I2c/03.i2c_slave.sv "$work/i2c_slave.sv"
cp 03.I2c/{01.design,04.tb}.sv "$work/"
(cd "$work" && vlib work && vlog -sv 01.design.sv 04.tb.sv &&
  vsim -c tb_i2c_system_top -do 'run -all; quit -f')
```

The saved run reports successful handshakes and one optimization warning. The test covers the transactions shown in the log.

[More verification examples](https://github.com/Sibiraj-M/SystemVerilog-Verification)
