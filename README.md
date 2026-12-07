
# AMBA AXI4 Full Multi-Master Interconnect with AXI4-to-APB Bridge

**RTL Design | SystemVerilog Verification | Cadence EDA | Open-Source EDA | Physical Design | RTL-to-GDS**

A three-master AMBA AXI4 interconnect integrated with an AXI4-to-APB bridge and six memory-mapped APB peripherals. The project covers RTL architecture, functional verification, simulation, synthesis, timing analysis, and physical implementation using both Cadence EDA tools and an open-source SkyWater SKY130A ASIC design flow.

**Author:** Thilak M.  
**Institution:** Indian Institute of Information Technology, Design and Manufacturing, Kurnool  
**Repository:** [GitHub – AXI4 Multi-Master Interconnect](https://github.com/thilakmohan/AXI-Protocol-with-AXI-to-APB-Bridge-RTL-to-GDS-)

---

## 1. Project Overview

This project implements a multi-master AXI4-based system in Verilog HDL. It allows three independent AXI masters to access a shared peripheral subsystem through a common interconnect.

The interconnect manages competing requests using round-robin arbitration and routes the five AXI channels:

- **AW** – Write Address
- **W** – Write Data
- **B** – Write Response
- **AR** – Read Address
- **R** – Read Data

An AXI4-to-APB bridge converts transactions from the AXI side into APB transfers. An APB address decoder selects one of six peripheral modules.

The complete design is organized into reusable RTL modules and is accompanied by SystemVerilog testbenches for individual blocks and system-level verification.

The project also includes synthesis and physical-design deliverables generated using commercial and open-source EDA environments. These include timing, area and power reports, physical verification reports, layout screenshots, and a final GDS database.

## 2. Key Features

- Three-master AXI4 interconnect.
- Round-robin arbitration for shared access.
- Independent AXI write-address, write-data, write-response, read-address and read-data routing.
- AXI4-to-APB protocol bridge.
- Six APB-connected peripherals.
- Memory-mapped peripheral address decoding.
- Invalid-address detection and error response handling.
- Modular Verilog RTL architecture.
- Dedicated SystemVerilog verification environment.
- Icarus Verilog simulation and GTKWave waveform analysis.
- Yosys logic synthesis and SkyWater SKY130A technology mapping.
- Cadence Innovus physical-design environment.
- OpenLane and OpenROAD physical-design flow.
- Static timing analysis using OpenSTA.
- Physical verification and layout inspection.
- Final GDS database and implementation reports.

## 3. Project Demonstration Videos

The following videos demonstrate the AXI4 system and peripheral functionality.

### 3.1 Five-Slave AXI4 System Demonstration

[![Watch Five-Slave AXI4 Demonstration](https://img.youtube.com/vi/Me-QM_CUiHc/hqdefault.jpg)](https://youtu.be/Me-QM_CUiHc)

[Watch the Five-Slave Demonstration on YouTube](https://youtu.be/Me-QM_CUiHc)

### 3.2 UART Slave Demonstration

[![Watch UART Slave Demonstration](https://img.youtube.com/vi/WoyVym6jsoY/hqdefault.jpg)](https://youtu.be/WoyVym6jsoY)

[Watch the UART Slave Demonstration on YouTube](https://youtu.be/WoyVym6jsoY)

## 4. System Architecture

The following diagram illustrates the three-master AXI4 interconnect, round-robin arbitration, AXI4-to-APB bridge, APB decoder and six connected peripherals.

![AMBA AXI4 System Architecture](AXI_Reports/Photos&Waveforms/AXI4_Architecture.png)

The three masters share a common downstream interface. Arbitration determines which master is granted access, and the routing logic maintains the corresponding channel ownership and response paths.

## 5. RTL Module Organization

All synthesizable Verilog source files are located in `rtl_codes/`.

| Module | Description |
|---|---|
| `axi4_system_top.v` | Top-level system integration |
| `axi4_interconnect_3m.v` | Three-master AXI4 interconnect |
| `axi4_rr_arbiter.v` | Round-robin arbitration |
| `axi4_aw_router.v` | Write-address routing |
| `axi4_w_router.v` | Write-data routing |
| `axi4_b_router.v` | Write-response routing |
| `axi4_ar_router.v` | Read-address routing |
| `axi4_r_router.v` | Read-data routing |
| `axi4_to_apb_bridge.v` | AXI4-to-APB protocol conversion |
| `axi4_addr_decode.v` | AXI-side address decoding logic |
| `apb_decoder.v` | APB peripheral address decoder |
| `apb_subsystem.v` | APB subsystem integration |
| `apb_peripherals_wrapper.v` | Peripheral wrapper integration |
| `apb_uart.v` | UART peripheral |
| `apb_spi.v` | SPI peripheral |
| `apb_i2c.v` | I2C peripheral |
| `apb_gpio.v` | GPIO peripheral |
| `apb_timer.v` | Timer peripheral |
| `apb_pwm.v` | PWM peripheral |

## 6. AXI4 Interconnect and Arbitration

The interconnect accepts requests from three AXI master interfaces.

The round-robin arbiter manages competing requests by rotating the priority among requesting masters. The granted master is retained until the relevant address handshake is completed.

The write path consists of:

1. Write-address arbitration and routing.
2. Write-data routing.
3. Write-response routing to the originating master.

The read path consists of:

1. Read-address arbitration and routing.
2. Read-response routing using transaction identification information.

The write-address router extends the master transaction ID with master identification information so that the response path can identify the originating master.

This architecture demonstrates the separation and coordination of AXI channel control logic.

## 7. AXI4-to-APB Bridge

The bridge translates AXI-side transactions into APB transfers.

It uses a finite-state machine with the following states:

| State | Function |
|---|---|
| `IDLE` | Waits for AXI transactions |
| `W_SETUP` | APB write setup phase |
| `W_ACCESS` | APB write access phase |
| `W_NEXT` | Waits for next write beat in multi-beat bursts |
| `W_RESP` | AXI write response |
| `R_SETUP` | APB read setup phase |
| `R_ACCESS` | APB read access phase |
| `R_RESP` | AXI read response |

The bridge handles APB `PREADY` and combinational `PSLVERR` responses and generates corresponding AXI `OKAY`/`SLVERR` responses.

**Current implementation scope:** The bridge supports aligned, 32-bit `FIXED` (`2'b00`), `INCR` (`2'b01`), and `WRAP` (`2'b10`, 2/4/8/16-beat) AXI4 bursts, with clean W-channel draining and `RLAST` generation. Reserved burst types, invalid `WRAP` lengths, non-32-bit sizes, and unaligned addresses return `SLVERR`. Single-transaction-at-a-time ordering is used at the bridge (no multiple outstanding transactions).

## 8. APB Peripheral Subsystem

Six APB peripherals are integrated into the system.

| Peripheral | Function |
|---|---|
| UART | Serial communication |
| SPI | Synchronous serial communication |
| I2C | Two-wire serial communication |
| GPIO | General-purpose digital input/output |
| TIMER | Programmable timer and event generation |
| PWM | Pulse-width modulation output generation |

### 8.1 Peripheral Address Map

Each peripheral is assigned a 64-KiB address region.

| Peripheral | Address Range |
|---|---|
| UART | `0x00000000 – 0x0000FFFF` |
| SPI | `0x00010000 – 0x0001FFFF` |
| I2C | `0x00020000 – 0x0002FFFF` |
| GPIO | `0x00030000 – 0x0003FFFF` |
| TIMER | `0x00040000 – 0x0004FFFF` |
| PWM | `0x00050000 – 0x0005FFFF` |

The APB decoder generates the appropriate peripheral select signal based on the address.

Unmapped addresses are detected and handled through the subsystem error-response logic.

## 9. Verification Environment

The project includes dedicated SystemVerilog testbenches in the `tb/` directory.

Verification is performed at multiple levels:

- Individual AXI router verification.
- Round-robin arbiter verification.
- AXI interconnect verification.
- AXI4-to-APB bridge verification.
- APB decoder verification.
- Individual peripheral verification.
- APB subsystem integration verification.
- Complete system-level verification.

### 9.1 Testbench Inventory

| Verification Target | Testbench |
|---|---|
| Complete AXI system (register readback) | `tb_axi4_system_top.sv` |
| Complete AXI system (bursts, contention, errors, functional) | `tb_axi4_full_comprehensive.sv` |
| APB peripheral wrapper | `tb_apb_peripherals_wrapper.sv` |
| AXI interconnect | `test_axi4_interconnect_3m.sv` |
| Round-robin arbiter | `test_axi4_rr_arbiter.sv` |
| AW router | `test_axi4_aw_router.sv` |
| W router | `test_axi4_w_router.sv` |
| B router | `test_axi4_b_router.sv` |
| AR router | `test_axi4_ar_router.sv` |
| R router | `test_axi4_r_router.sv` |
| AXI-to-APB bridge | `test_axi4_to_apb_bridge.sv` |
| Address decoder | `test_addr_decode.sv` |
| APB decoder | `test_apb_decoder.sv` |
| UART | `test_apb_uart.sv` |
| SPI | `test_apb_spi.sv` |
| I2C | `test_apb_i2c.sv` |
| GPIO | `test_apb_gpio.sv` |
| Timer | `test_apb_timer.sv` |
| PWM | `test_apb_pwm.sv` |
| APB subsystem | `test_apb_subsystem.sv` |

The project summary in `AXI_Reports/Output_reports/OpenSourcetools.txt` records:

**42 passed and 0 failed functional simulation tests.**

The repository also contains compiled simulation outputs and VCD waveform files in `vvp/`. All **20 SystemVerilog testbenches** in `tb/` pass under Icarus Verilog (`iverilog -g2012` + `vvp`).

### 9.2 UVM 1.1d Verification Environment (`uvm_tb/`)

A 3-master **UVM 1.1d** verification environment is provided in `uvm_tb/` for **Questa**:

- `axi4_if.sv` – SystemVerilog AXI4 master interface (M0, M1, M2).
- `axi4_seq_item.sv` – AXI4 transaction item (bursts, strobes, IDs, `AW/W` ordering, `BREADY`/`RREADY` delays).
- `axi4_master_driver.sv` / `axi4_master_monitor.sv` / `axi4_master_agent.sv` – Active AXI4 master agents.
- `axi4_scoreboard.sv` – Golden reference model checking `BID`/`RID`, `RLAST`, `BRESP`/`RRESP`, byte-strobed register state, and readback `RDATA` across all 6 slaves and unmapped regions.
- `axi4_coverage.sv` – Functional coverage tracking (`3/3` masters, `7/7` slaves+unmapped, `100.00%` `Master × Slave × Direction` cross coverage).
- `axi4_sequences.sv` / `axi4_uvm_tests.sv` / `tb_uvm_top.sv` – Directed, multi-beat `INCR`/`FIXED`/`WRAP` burst, error/`SLVERR` injection, parallel 3-master contention, and random stress regression (**358 transactions / 427 beats passed, 0 failed**).

Run the UVM regression in PowerShell with Questa:

```powershell
vlib vvp\uvm_work
$rtl = Get-ChildItem -Path "rtl_codes\*.v" | ForEach-Object { $_.FullName }
vlog -work vvp\uvm_work -sv +incdir+uvm_tb +incdir+D:\Questa\questa_fse\verilog_src\uvm-1.1d\src $rtl uvm_tb\axi4_if.sv uvm_tb\tb_uvm_top.sv
vsim -c -lib vvp/uvm_work tb_uvm_top -do "run -all; quit -f"
```

## 10. Simulation and Waveform Analysis

The design was simulated using Icarus Verilog.

GTKWave was used to inspect generated VCD waveform files and examine signal-level behavior.

Available VCD waveform files are stored in `vvp/`:

- [`axi4_system_top.vcd`](vvp/axi4_system_top.vcd) – system-level AXI4 and APB activity.
- [`apb_peripherals_wrapper.vcd`](vvp/apb_peripherals_wrapper.vcd) – APB peripheral-wrapper activity.

Waveform screenshots are stored in `AXI_Reports/Photos&Waveforms/`:

- [AXI4 waveform capture 1](AXI_Reports/Photos&Waveforms/AXI4_Waveform_1.jpeg)
- [AXI4 waveform capture 2](AXI_Reports/Photos&Waveforms/AXI4_Waveform_2.jpeg)
- [AXI/APB waveform overview](AXI_Reports/Photos&Waveforms/AXI_APB_Waveforms.png)

Open the VCD files with GTKWave to inspect the signal transitions. The screenshots provide quick visual references in the repository.

These waveforms can be used to examine:

- AXI address and data handshakes.
- Arbitration and grant behavior.
- APB setup and access phases.
- Peripheral select signals.
- Read and write responses.
- FSM state transitions.

### 10.2 Simulation Tools

| Tool | Purpose |
|---|---|
| Icarus Verilog | RTL compilation and functional simulation |
| GTKWave | VCD waveform visualization and debugging |
| Verilator | RTL analysis and design checks |
| SystemVerilog | Testbench development and verification |

## 11. Synthesis and Physical Design – Dual Technology Flow

The project includes implementation work using both **Cadence commercial EDA tools with a 180 nm technology** and an **open-source SkyWater SKY130A flow with a 130 nm technology**.

These environments are documented separately because their implementation databases, configurations, libraries and reports may represent different runs.

### 11.1 Cadence Commercial EDA Flow – 180 nm

Cadence tools were used for commercial physical-design activities and implementation analysis.

| Parameter | Details |
|---|---|
| EDA Tool | Cadence Innovus 21.15 |
| Technology Node | 180 nm |
| Design Activity | Physical-design implementation and layout analysis |
| Environment | Commercial Cadence EDA |

The Cadence-related screenshots and reports in `AXI_Reports/` provide supporting evidence of the work performed in this environment.

The Innovus environment provides practical exposure to commercial ASIC physical-design workflows and implementation databases.

**Note:** Cadence Genus and Tempus are not listed as tools used in this README because their execution has not been independently established from the project records reviewed. They should only be added if they were actually used and corresponding reports or project evidence are available.

### 11.2 Open-Source EDA Flow – SkyWater SKY130A (130 nm)

The open-source implementation used the SkyWater SKY130A process design kit.

| Parameter | Details |
|---|---|
| Technology | SkyWater SKY130A |
| Technology Node | 130 nm |
| RTL Synthesis | Yosys |
| Static Timing Analysis | OpenSTA |
| Physical Design | OpenLane 1.0.2 and OpenROAD |
| Layout Inspection | KLayout and Magic |

The open-source toolchain includes the following tools:

| Tool | Purpose in the Project |
|---|---|
| Icarus Verilog | Compiling and running Verilog RTL and SystemVerilog testbenches for functional simulation |
| GTKWave | Viewing and debugging simulation waveforms in VCD format |
| Verilator | RTL analysis and design checks |
| Yosys | RTL synthesis, logic optimization and technology mapping to the target standard-cell library |
| OpenSTA | Static timing analysis and evaluation of setup and hold timing |
| OpenLane 1.0.2 | Managing the RTL-to-GDS implementation flow |
| OpenROAD | Physical-design operations and implementation within the open-source flow |
| SkyWater SKY130A PDK | Process design kit providing standard-cell technology and physical-design information |
| Magic | Layout inspection and physical verification activities |
| KLayout | Viewing and inspecting the generated layout and GDS database |
| Linux | Running EDA tools and managing the implementation environment |
| Tcl | Tool configuration, command execution and flow automation |

### 11.3 Open-Source Implementation Metrics

The following values are reported in `AXI_Reports/Output_reports/OpenSourcetools.txt`.

| Metric | Reported Result |
|---|---:|
| Technology | SkyWater SKY130A (130 nm) |
| Mapped standard cells | 4,543 |
| Mapped cell area | 46,444.544 library area units |
| Worst setup slack | +9.05 ns |
| Worst hold slack | +0.30 ns |
| Approximate critical path delay | 2.7 ns |
| Estimated total power | Approximately 11.0 mW |

These are implementation-flow results, not measurements from fabricated silicon.

Area is retained in the library's reported area units and is not assumed to be square micrometres.

Power and timing results depend on constraints, libraries, process corners and activity assumptions.

### 11.4 Power Analysis

The reported power breakdown is:

| Component | Reported Power |
|---|---:|
| Internal power | 5.24 mW |
| Switching power | 5.78 mW |
| Leakage power | Approximately 0.0000488 mW |
| Total estimated power | Approximately 11.0 mW |

These values are estimates from the implementation flow and are not direct silicon measurements.

### 11.5 Comparison of the Two Tool Environments

| Design Activity | Cadence Environment | Open-Source Environment |
|---|---|---|
| Technology node | 180 nm | 130 nm |
| Technology platform | Cadence-configured 180 nm technology | SkyWater SKY130A PDK |
| Physical-design environment | Cadence Innovus 21.15 | OpenLane and OpenROAD |
| RTL synthesis | Not specified in the available Cadence evidence | Yosys |
| Static timing analysis | Not specified in the available Cadence evidence | OpenSTA |
| Layout inspection | Innovus design database | KLayout and Magic |
| Physical verification | Cadence reports, where available | Open-source physical verification reports |

The two environments demonstrate experience with both commercial and open-source ASIC implementation workflows.

Their metrics should not be directly compared unless both runs use equivalent RTL, libraries, constraints, process corners and implementation settings.

## 12. Physical Verification, Reports and GDS

The `AXI_Reports/` directory contains physical-design reports, implementation screenshots and the final GDS database.

### 12.1 Physical Verification Reports

| Report | Purpose |
|---|---|
| `01_signoff_lvs_connectivity.txt` | Connectivity verification results |
| `02_signoff_drc.txt` | Design-rule check results |
| `03_signoff_antenna.txt` | Antenna verification results |
| `06_metal_density.txt` | Metal-density verification results |
| `OpenSourcetools.txt` | Open-source flow summary, synthesis, timing and power metrics |

The checked-in DRC report states that no DRC violations were found.

The connectivity report states that no connectivity problems or warnings were found.

**Antenna verification note:** The separate antenna report states no violations, while the implementation summary mentions eight net violations and eight pin violations. These records need to be reconciled against the same final routed run before claiming unconditional antenna-clean signoff.

### 12.2 Final Layout Database

The project includes the final GDS database:

`AXI_Reports/Output_reports/axi4_system_top_final.gds`

The GDS file represents the physical layout database generated during the implementation work. It can be inspected using compatible layout tools such as KLayout or Magic.

### 12.3 Physical-Design Evidence

The project report directory also contains screenshots and reports associated with design and implementation activities, including:

- Schematic representation.
- Simulation waveforms.
- Simulation output.
- Physical layout views.
- Timing analysis.
- Area analysis.
- Power analysis.
- Physical verification reports.

## 13. Project Screenshots and Visual Evidence

The following screenshots are included in `AXI_Reports/`.

### 13.1 Schematic

![AXI APB Schematic](AXI_Reports/Photos&Waveforms/AXI_APB_Schematic.png)

### 13.2 Simulation Waveforms

![AXI APB Waveforms](AXI_Reports/Photos&Waveforms/AXI_APB_Waveforms.png)

### 13.3 Simulation Output

![Simulation Output](AXI_Reports/Photos&Waveforms/AXI_APB_nclaunch_output.png)

### 13.4 Physical Layout

![AXI APB Layout](AXI_Reports/Photos&Waveforms/AXI_APB_Layout.png)

![AXI APB Layout 2](AXI_Reports/Photos&Waveforms/AXI_APB_Layout2.png)

### 13.5 Timing Analysis

![Timing Analysis](AXI_Reports/Photos&Waveforms/AXI_APB_timing.png)

![Timing Analysis 2](AXI_Reports/Photos&Waveforms/AXI_APB_timing2.png)

### 13.6 Area Analysis

![Area Analysis](AXI_Reports/Photos&Waveforms/AXI_area.png)

### 13.7 Power Analysis

![Power Analysis](AXI_Reports/Photos&Waveforms/AXI_Power.png)

## 14. Repository Structure

The repository is organized into RTL source code, SystemVerilog testbenches, simulation outputs, reports, waveform captures and physical-design evidence.

```text
AXI-Protocol-with-AXI-to-APB-Bridge-RTL-to-GDS-
│
├── AXI4_APB_Project_Report.pdf
├── AXI_Reports/
│   ├── AXI4_APB_Project_Report.pdf
│   ├── System_Verilog_versus_UVM-based_Verification_of_AXI4-Lite_Arbitration (1).pdf
│   ├── Output_reports/
│   │   ├── 01_signoff_lvs_connectivity.txt
│   │   ├── 02_signoff_drc.txt
│   │   ├── 03_signoff_antenna.txt
│   │   ├── 06_metal_density.txt
│   │   ├── OpenSourcetools.txt
│   │   └── axi4_system_top_final.gds
│   └── Photos&Waveforms/
│       ├── AXI4_Architecture.png
│       ├── AXI4_Waveform_1.jpeg
│       ├── AXI4_Waveform_2.jpeg
│       ├── AXI_APB_Schematic.png
│       ├── AXI_APB_Waveforms.png
│       ├── AXI_APB_nclaunch_output.png
│       ├── AXI_APB_Layout.png
│       ├── AXI_APB_Layout2.png
│       ├── AXI_APB_timing.png
│       ├── AXI_APB_timing2.png
│       ├── AXI_area.png
│       └── AXI_Power.png
│
├── rtl_codes/
│   ├── AXI4 interconnect, routers and arbitration RTL
│   ├── AXI4-to-APB bridge and address decoder
│   └── APB subsystem and six peripheral RTL modules
│
├── tb/
│   ├── tb_axi4_system_top.sv
│   ├── tb_axi4_full_comprehensive.sv
│   ├── tb_apb_peripherals_wrapper.sv
│   └── Individual router, bridge, decoder and peripheral testbenches
│
├── uvm_tb/
│   ├── axi4_if.sv
│   ├── axi4_seq_item.sv
│   ├── axi4_master_driver.sv
│   ├── axi4_master_monitor.sv
│   ├── axi4_master_agent.sv
│   ├── axi4_scoreboard.sv
│   ├── axi4_coverage.sv
│   ├── axi4_env.sv
│   ├── axi4_sequences.sv
│   ├── axi4_uvm_tests.sv
│   └── tb_uvm_top.sv
│
└── vvp/
    ├── Compiled simulation executables
    ├── axi4_system_top.vcd
    └── apb_peripherals_wrapper.vcd
```

## 15. Current Limitations and Future Scope

The current project provides a functional multi-master interconnect and peripheral subsystem. Several improvements can extend its capability.

- Add multiple outstanding transaction tracking and out-of-order response ID management.
- Add SVA protocol assertions and formal verification.
- Re-run synthesis, STA, and physical-design signoff (Yosys/OpenLane/Innovus) for the updated SoC-ready RTL.
- Reconcile the antenna verification reports.
- Add reproducible synthesis and physical-design scripts.
- Integrate the complete system with an FPGA demonstration package and documented peripheral hardware tests.

## 16. Learning Outcomes

Through this project, the following concepts and practical skills were developed.

### RTL Design and Verification

- AMBA AXI4 protocol architecture.
- APB protocol and memory-mapped peripheral design.
- Multi-master arbitration.
- AXI channel routing and response management.
- Finite-state-machine design.
- Verilog RTL development.
- SystemVerilog testbench development.
- Functional simulation and waveform debugging.

### Synthesis and Static Timing Analysis

- RTL synthesis and logic optimization.
- Standard-cell technology mapping.
- Static timing analysis.
- Setup and hold timing evaluation.
- Timing report interpretation.

### Physical Design

- Commercial EDA environment exposure using Cadence Innovus.
- Open-source physical-design flow using OpenLane and OpenROAD.
- 180 nm Cadence technology environment.
- SkyWater SKY130A 130 nm standard-cell technology.
- Layout inspection using KLayout and Magic.
- DRC and connectivity report interpretation.
- GDS database generation and inspection.

### EDA Tools and Workflow

- Working with commercial and open-source EDA environments.
- Linux-based EDA workflows.
- Tcl-based tool interaction.
- Reading synthesis, timing, area, power and physical verification reports.

## 17. Conclusion

This project demonstrates an end-to-end digital design workflow, starting from RTL architecture and progressing through functional verification, synthesis, timing analysis and physical implementation.

The three-master AXI4 interconnect, round-robin arbitration, AXI4-to-APB bridge and six APB peripherals form a modular system suitable for studying SoC interconnect design.

An important aspect of the project is the use of both Cadence and open-source EDA environments. This provided practical exposure to commercial physical-design workflows using a 180 nm technology environment and open-source RTL-to-GDS implementation using the SkyWater SKY130A 130 nm technology.

The accompanying SystemVerilog testbenches, simulation waveforms, implementation reports, screenshots, demonstration videos and final GDS database provide supporting evidence of the project work.

The project serves as a practical foundation for further work in RTL design, ASIC design, design verification and physical design.

For more details, please refer to the PDF project report named `AXI4_APB_Project_Report.pdf` in the `AXI_Reports/` directory.

---

**[GitHub Repository](https://github.com/thilakmohan/AXI-Protocol-with-AXI-to-APB-Bridge-RTL-to-GDS-)** · **[GitHub Profile](https://github.com/thilakmohan)**
