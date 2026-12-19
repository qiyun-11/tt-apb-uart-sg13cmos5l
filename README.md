# APB UART for Tiny Tapeout IHP

Copyright 2026 qiyun-11. Licensed under Apache-2.0.

Target: TTIHP27a, ihp-sg13cmos5l, 1x2 tiles, 20 ns. See [protocol and wiring](docs/info.md).

Use GitHub Actions **test**, **docs** and **gds**. Inspect the precheck, gate-level test and viewer jobs as well as the GDS artifact. A successful run does not submit the design.

Local Linux reproduction with Docker, Icarus Verilog, make and Python virtual environments:

```sh
git clone https://github.com/TinyTapeout/tt-support-tools tt
git -C tt checkout a329b99ef7e38e8c7953c06e2a02fb94bf67dbdd
python3.12 -m venv .venv
. .venv/bin/activate
pip install -r tt/requirements.txt librelane==3.1.0rc1
export PDK=ihp-sg13cmos5l PDK_ROOT="$HOME/.ciel"
ciel enable --pdk ihp-sg13 e73adb4045731ddec21634146d536380057f6a26
python tt/tt_tool.py --create-user-config --pdk "$PDK"
python tt/tt_tool.py --harden --pdk "$PDK"
python tt/tt_tool.py --create-tt-submission --pdk "$PDK"
python3.11 -m venv .sim
. .sim/bin/activate
pip install -r test/requirements.txt
cd test
make clean && make && python -m cocotb_tools.check_results results.xml
cp ../tt_submission/tt_um_sl_apb_uart.v gate_level_netlist.v
make clean && make GATES=yes && python -m cocotb_tools.check_results results.xml
```

The testbench connects TX to RX internally for loopback. The hardware requires an external connection. Tests also drive an independent RX frame, framing error and FIFO overrun. Keep the PDK-specific IO and cell models separate from the synthesizable sources.

