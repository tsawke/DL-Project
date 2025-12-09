# Simulation Verification Guide / 仿真验证指南

This document provides instructions on how to simulate the project using Xilinx Vivado. It covers a minimal example and the main Matrix Calculator project.
本文档提供了使用 Xilinx Vivado 仿真本项目的指南。涵盖了一个极简示例和主矩阵计算器项目。

---

## 1. Minimal Example: Simple Adder
## 1. 极简示例：简单加法器

This example verifies that your Vivado environment works correctly.
此示例用于验证您的 Vivado 环境是否正常工作。

### Location / 位置
- **Source Code / 源代码**: `g:\DL-Project\sim_example\rtl\simple_adder.v`
- **Testbench / 测试平台**: `g:\DL-Project\sim_example\tb\tb_simple_adder.v`
- **Run Script / 运行脚本**: `g:\DL-Project\sim_example\run_gui.bat`

### How to Run / 如何运行

1. Navigate to the example directory:
   导航到示例目录：
   ```bash
   cd g:\DL-Project\sim_example
   ```

2. Double-click **`run_gui.bat`** (or run it from terminal).
   双击 **`run_gui.bat`**（或在终端运行）。

3. Vivado will open, compile the codes, and launch the Waveform window.
   Vivado 将打开，编译代码，并启动波形窗口。

4. **Verify Output**: In the Tcl Console at the bottom, look for:
   **验证输出**：在底部的 Tcl 控制台查找：
   ```text
   Pass: 3+4 = 7
   Pass: 15+1 = 16
   Simulation Finished.
   ```
   If you see waveforms appearing, the simulation is successful.
   如果您看到波形出现，则仿真成功。

---

## 2. Main Project: Matrix Calculator
## 2. 主项目：矩阵计算器

This simulates the full system, including UART, FSM, and Matrix Operations.
此部分仿真完整系统，包括 UART、状态机和矩阵运算。

### Location / 位置
- **Top Module / 顶层模块**: `g:\DL-Project\rtl\matrix_calc_top.v`
- **Testbench / 测试平台**: `g:\DL-Project\tb\tb_matrix_calc_top.v`

### How to Run / 如何运行

**Option A: Using Tcl Script (Recommended) / 方案 A：使用 Tcl 脚本（推荐）**

1. Create a running script similar to the example, or use the manual steps below.
   创建一个类似于示例的运行脚本，或使用以下手动步骤。

2. Open Vivado and start a project/simulation flow:
   打开 Vivado 并启动项目/仿真流程：
   ```bash
   vivado -mode gui
   ```

3. In Tcl Console, execute:
   在 Tcl 控制台中执行：
   ```tcl
   # Create project in memory
   create_project -force sim_main_proj ./vivado_sim_main -part xc7a35tcpg236-1

   # Add all RTL files
   add_files [glob g:/DL-Project/rtl/*.v]

   # Add Testbench
   add_files -fileset sim_1 g:/DL-Project/tb/tb_matrix_calc_top.v

   # Set Top
   set_property top tb_matrix_calc_top [get_filesets sim_1]

   # Run Simulation
   launch_simulation
   ```

4. **Observe Waveforms / 观察波形**:
   - The testbench sends UART bytes "2", " ", "2", "\n".
   - 测试平台发送 UART 字节 "2", " ", "2", "\n"。
   - You should see `uart_rx` toggling and `state` transitions in `ctrl_fsm`.
   - 您应该看到 `uart_rx` 翻转以及 `ctrl_fsm` 中的 `state` 状态跳转。

---

## 3. Common Issues / 常见问题

- **"Vivado not found" / "找不到 Vivado"**:
  - Edit `run_gui.bat` and set `VIVADO_CMD` to your full install path, e.g., `C:\Xilinx\Vivado\2024.2\bin\vivado.bat`.
  - 编辑 `run_gui.bat`，将 `VIVADO_CMD` 设置为您的完整安装路径，例如 `C:\Xilinx\Vivado\2024.2\bin\vivado.bat`。

- **Waveform Empty / 波形为空**:
  - Click the "Run All" (Play button) or type `run all` in Tcl Console.
  - 点击“全部运行”（播放按钮）或在 Tcl 控制台输入 `run all`。
