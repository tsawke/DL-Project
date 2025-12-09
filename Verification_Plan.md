# Verification Plan Without Hardware / 无硬件验证计划

This plan details how to verify the FPGA Matrix Calculator using Vivado Simulation.
本计划详细说明通过 Vivado 仿真验证 FPGA 矩阵计算器的方法。

---

## 1. Prerequisites / 准备工作

Ensure you have created the simulation scripts.
确保已经创建了仿真脚本。

1.  **Launch Simulation / 启动仿真**:
    *   Double-click `run_simulation.bat`.
    *   双击运行 `run_simulation.bat`。
    *   Vivado GUI will open with the Waveform Viewer.
    *   Vivado 图形界面将会打开并显示波形窗口。

2.  **Control Waveform / 控制波形**:
    *   **Run All (Play button)**: Run simulation indefinitely.
    *   **全部运行 (播放按钮)**: 无限期运行仿真。
    *   **Restart**: Reset simulation time to 0.
    *   **重启**: 重置仿真时间为 0。
    *   **Relaunch**: Re-compile and restart (use after code changes).
    *   **重新加载**: 重新编译并重启 (修改代码后使用)。

---

## 2. Verification Scenarios / 验证场景

We will verify features by observing waveforms in `tb_matrix_calc_top`.
我们将通过观察 `tb_matrix_calc_top` 中的波形来验证功能。

### Scenario A: Matrix Input (Existing in Testbench) / 场景 A: 矩阵输入 (测试平台中已存在)

*   **Action**: The testbench sends "2 2" via UART.
*   **操作**: 测试平台通过 UART 发送 "2 2"。
*   **Expected Behavior / 预期行为**:
    1.  `sw` is set to 0 (Input Mode).
    2.  `uart_rx` toggles as data is sent.
    3.  `led[3]` (UART RX Activity) should blink.
    4.  Internal state `u_dut.u_ctrl.state` should transition:
        *   `1` (Main Menu) -> `2` (Decode) -> `3` (Wait Dim) -> `4` (Wait Data).

### Scenario B: Random Matrix Generation / 场景 B: 随机矩阵生成

*   **How to Verify / 如何验证**:
    1.  Modify `tb_matrix_calc_top.v`: Set `sw = 1` (Random Mode) instead of 0.
    2.  修改 `tb_matrix_calc_top.v`: 将 `sw` 设为 1 (随机模式)。
    3.  Send "2 2 1" via UART (2x2, 1 matrix).
    4.  通过 UART 发送 "2 2 1" (2x2, 1 个矩阵)。
*   **Check Signals / 检查信号**:
    *   `u_dut.rng_data`: Should change value.
    *   `u_dut.mem_wdata`: Should show random numbers being written.
    *   `u_dut.ctrl_fsm.state`: Should go to `S_GEN_RUN` (8).

### Scenario C: Matrix Operations (Add) / 场景 C: 矩阵运算 (加法)

*   **How to Verify / 如何验证**:
    1.  First, input two matrices (Scenario A logic twice).
    2.  首先输入两个矩阵 (运行两次场景 A 的逻辑)。
    3.  Set `sw = 3` (Op Mode).
    4.  设置 `sw = 3` (运算模式)。
    5.  Set `sw[2:0] = 1` (Add Mode) during `S_OP_SELECT_TYPE`.
    6.  在 `S_OP_SELECT_TYPE` 状态期间设置 `sw[2:0] = 1` (加法)。
*   **Check Signals / 检查信号**:
    *   `u_dut.op_start`: Should go high.
    *   `u_dut.mem_rdata`: Should read values from memory.
    *   `u_dut.mem_wdata`: Should match the sum (`A + B`).

---

## 3. Step-by-Step Executable Plan / 分步执行计划

I will update the testbench to simulate a full flow automatically.
我将更新测试平台以自动模拟完整流程。

1.  **Modify Testbench**: Create a task `send_cmd` to simplify sending strings.
    **修改测试平台**: 创建 `send_cmd` 任务以简化字符串发送。
2.  **Run Simulation with Waveform**: Verify the following sequence:
    **运行仿真并观察波形**: 验证以下序列:
    *   Reset -> Menu
    *   Input Matrix A (2x2)
    *   Input Matrix B (2x2)
    *   Select Add Operation
    *   Verify Result in Memory
