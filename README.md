# Parameterized Asynchronous FIFO (CDC Design & Artix-7 Implementation)

A parameterized, synthesis-ready Asynchronous FIFO (`DATA_WIDTH=8`, `ADDR_WIDTH=4`, 16-word depth) engineered for reliable Clock Domain Crossing (CDC) between independent write (`100 MHz`) and read (`76.9 MHz`) clock domains.

## Architecture & CDC Strategy
- **Gray-Coded Pointers (`rptr_empty`, `wptr_full`):** Binary read/write addresses are converted to Gray code prior to crossing clock domains so at most 1 bit transitions per clock cycle, eliminating multi-bit bus skew corruption.
- **Two-Flip-Flop Synchronizers (`two_ff_sync`):** Double-registers Gray-coded pointers (`sync_r2w`, `sync_w2r`) into the destination clock domain to resolve metastability.
- **Dual-Port Memory (`fifomem`):** Parameterized register array inferred into Artix-7 distributed LUTRAM (`6 LUTRAMs`) with full/empty overflow and underflow protection.
- **Bounded CDC Skew Constraints (`async_fifo.xdc`):** Declares asynchronous clock groups (`set_clock_groups -asynchronous`) alongside `set_max_delay -datapath_only` constraints capped to 1 destination clock period (`10.0 ns` and `13.0 ns`).

![RTL Elaborated Schematic](docs/rtl_schematic.png)

## Self-Checking Verification (`async_fifo_tb.sv`)
Verified in Vivado XSim using a SystemVerilog scoreboard (`ref_queue[$]`) across four corner-case scenarios with **0 errors**:
1. **Reset Behavior:** Verified initial `rempty = 1` and `wfull = 0` assertion.
2. **Burst Write & Overflow Guard:** Filled all 16 entries and attempted 4 extra writes; confirmed `wfull` assertion blocks memory corruption.
3. **Burst Read & Underflow Guard:** Drained all 16 entries and attempted 4 extra reads; confirmed `rempty` assertion blocks pointer underflow.
4. **Randomized Asynchronous Stress Test:** Executed 60 cycles of randomized simultaneous read/write bursts across `100 MHz` and `76.9 MHz` clocks with cycle-accurate scoreboard checking.

## Post-Implementation Timing & Utilization (Artix-7 `xc7a35tcpg236-1`)

| Metric | Result | Target / Available | Status |
| :--- | :--- | :--- | :--- |
| **Worst Negative Slack (WNS)** | `+6.751 ns` | `10.000 ns` (`wclk`) / `13.000 ns` (`rclk`) | Met (`0` failing endpoints) |
| **Worst Hold Slack (WHS)** | `+0.095 ns` | `0.000 ns` | Met (`0` failing endpoints) |
| **CDC Sign-Off (`report_cdc`)** | `0` Unsafe Paths | All crossings synchronized | Clean |
| **Slice LUTs** | `26` | `20,800` (`0.13%`) | Met |
| **LUTRAM** | `6` | `9,600` (`0.06%`) | Met |
| **Flip-Flops (FF)** | `40` | `41,600` (`0.10%`) | Met |
| **Global Clock Buffers (BUFG)** | `2` | `32` (`6.25%`) | Met |

*Note: Post-implementation DRC shows only `UCIO-1` / `NSTD-1` (unassigned `PACKAGE_PIN` and `IOSTANDARD` on the 24 top-level ports), which is expected for standalone IP core evaluation prior to SoC/board top-level integration.*

### Implementation Results
| Setup Timing | Hold Timing |
| :---: | :---: |
| ![Setup Timing](docs/setup_slack_timing.png) | ![Hold Timing](docs/hold_slack_timing.png) |

| Resource Utilization | Post-Route Floorplan (`X0Y0`) |
| :---: | :---: |
| ![Utilization](docs/utilization_post_implementation.png) | ![Device Floorplan](docs/device_post_implementation.png) |