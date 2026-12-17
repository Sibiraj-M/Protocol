#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
sim="${VERILATOR:-verilator}"
if ! command -v "$sim" >/dev/null && [[ "$sim" == verilator ]]; then sim=verilator-cli; fi
work=$(mktemp -d)
echo "Simulation files: $work"
run() {
  local top=$1 dir="$work/$1"
  shift
  mkdir -p "$dir"
  "$sim" --binary --timing --trace -Wno-fatal -j 2 --Mdir "$dir" --top-module "$top" "$@"
  (cd "$dir" && "./V$top" | tee result.log)
  grep -q '^PASS:' "$dir/result.log"
}
run tb_Apb -I01.APB 01.APB/01.Top_module.v 01.APB/04.Testbench.v
run uart_tb 02.UART/*.v
run tb_i2c_system_top -I03.I2c 03.I2c/01.design.sv 03.I2c/04.tb.sv
