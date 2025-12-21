# FPGA Matrix Calculator - System Architecture & User Manual
# FPGA 矩阵计算器 - 系统架构与使用说明书

> **Project Defense Documentation** | **项目答辩专用文档**
> *Designing a Hardware-Accelerated “Mini-OS” for Matrix Computation*
> *设计一个用于矩阵计算的硬件加速“迷你操作系统”*

---

## 1. Project Overview / 项目简介

### 1.1 Introduction (English)
This project is not merely a calculator; it is a **System-on-Chip (SoC) prototype** designed for matrix arithmetic. Implemented on the Xilinx Artix-7 FPGA (EGO1), it features a centralized Finite State Machine (FSM) that orchestrates memory, arithmetic logic, and I/O interfaces. The system supports dynamic matrix storage, hardware-based random number generation, and a dedicated **Convolutional Neural Network (CNN) accelerator** unit.

A custom **Web-based GUI** (using Web Serial API) serves as the host software, providing a modern interface for input, control, and real-time verification of hardware results.

### 1.2 项目简介 (中文)
本项目不仅仅是一个计算器，而是一个专为矩阵运算设计的**片上系统 (SoC) 原型**。项目基于 Xilinx Artix-7 FPGA (EGO1) 实现，通过一个集中式的有限状态机 (FSM) 统一调度存储器、算术逻辑单元和 I/O 接口。系统支持动态矩阵存储、基于硬件的真随机数生成，以及一个专用的 **卷积神经网络 (CNN) 加速器**单元。

此外，项目包含一个基于 **Web Serial API** 的定制化 **Web 上位机**，为用户提供了极具现代感的交互界面，支持数据输入、系统控制以及硬件计算结果的实时验证。

---

## 2. System Architecture / 系统架构

The architecture mimics a simplified computer system with distinct Control, Data, and I/O planes.
系统架构模仿了简化的计算机系统，包含独立的控制平面、数据平面和 I/O 平面。

### 2.1 Block Diagram Description / 架构模块描述
The system is centered around `matrix_calc_top`, connecting the following subsystems:
系统以 `matrix_calc_top` 为核心，连接以下子系统：

1.  **The Controller (Brain)**:
    *   **Module**: `ctrl_fsm.v`
    *   **Function**: A complex State Machine (>30 states) acting as the CPU. It fetches "instructions" (User Inputs), decodes them (Op Code Analysis), and dispatches tasks to the ALU or Memory.
    *   **功能**: 做为“CPU”的复杂状态机（超过30个状态）。它获取“指令”（用户输入），解码（操作码分析），并将任务分发给 ALU 或内存。

2.  **The Data Path (Storage & Compute)**:
    *   **Storage (`matrix_mem.v`)**: A Dual-Port RAM acting as the system Heap. It manages multiple "Slots" (A, B, Result) for temporary matrix storage.
    *   **ALU (`matrix_op.v`)**: The arithmetic core. Handles Matrix Addition ($A+B$), Multiplication ($A \times B$), Transpose ($A^T$), and Scalar Multiplication ($k \times A$).
    *   **Accelerator (`conv2d.v`)**: A dedicated hardware engine for Image Processing. It reads a 10x12 image from ROM and applies a user-defined 3x3 kernel to generate a Feature Map.
    *   **RNG (`rand_matrix_gen.v`)**: A hardware LFSR providing pseudo-random data to fill matrices instantly.

3.  **The Interface (I/O)**:
    *   **Communication (`uart_rx/tx`)**: The bridge between FPGA and PC. Implements a custom ASCII protocol.
    *   **Command Parser (`uart_cmd_parser`)**: Decodes ASCII streams into binary data (Dimensions, Values, Configs).
    *   **HMI**: Segment Displays (Timer/Status) and LEDs (Error/Debug) provide immediate physical feedback.

### 2.2 Module Hierarchy / 模块层级图

```text
matrix_calc_top (Top Level)
├── ctrl_fsm (Main Controller)
├── matrix_mem (Data Storage - Slot System)
├── matrix_op (General Matrix ALU)
├── conv2d (Convolution Accelerator + ROM)
├── rand_matrix_gen (Includes RNG - LFSR)
├── uart_rx & uart_tx (Physical Layer)
├── uart_cmd_parser (Protocol Layer)
├── uart_display (Output Formatter)
└── seg_driver & led_driver (On-board IO)
```

---

## 3. Hardware Implementation Details / 硬件实现细节

### 3.1 Finite State Machine (FSM) Logic
The FSM is the most critical component, ensuring system stability. It manages the following lifecycle:
FSM 是保证系统稳定性的关键组件，管理着以下生命周期：

1.  **Idle/Menu**: Waits for Mode Switch (`SW[7:5]`) and Confirm (`BTN0`).
2.  **Input/Decode**: Parses UART stream. If data is invalid (e.g., dim > 5), it transitions to `S_ERROR`.
3.  **Execution**: Locks the bus, enables `matrix_op` or `conv2d`, and waits for the `done` signal.
4.  **Display**: Reads result memory and streams data to UART.
5.  **Exception Handling**:
    *   If operands match incorrectly (e.g., adding 2x2 to 3x3), FSM enters `S_ERROR`.
    *   A robust **Countdown Timer** (`countdown_timer.v`) waits 10s for correction before auto-resetting, preventing deadlocks.

### 3.2 Convolution Accelerator Design / 卷积加速器设计
*   **Architecture**: Sliding Window approach.
*   **Memory Integration**:
    *   **Input**: Read from `input_image_rom` (10x12).
    *   **Kernel**: Read from `matrix_mem` (User-defined 3x3).
    *   **Output**: Written back to `matrix_mem` (8x10).
*   **Pipeline**: The module calculates one pixel per clock cycle (after pipeline fill), drastically faster than software.

---

## 4. Software & GUI / 软件与上位机

> **Location**: `/gui` folder. Open `index.html` in Chrome/Edge.

### 4.1 Features / 功能
*   **Web Serial API**: Native browser-to-FPGA communication without installing drivers.
*   **Shadow Verification**: The JavaScript engine acts as a "Golden Model". It performs the same calculation locally and compares it with the FPGA output in real-time.
    *   **Green Log**: Match Confirmed (Bit-perfect).
    *   **Red Log**: Mismatch (Hardware Bug or Communication Error).
*   **Cyberpunk UI**: Visualizes the flow of data with aesthetic animations.

### 4.2 Workflow / 工作流
1.  **Connect**: Click "INITIALIZE LINK" to open the serial port (Baud: 115200).
2.  **Input**: Use the Grid or "Random Fill" to prepare a matrix. Click "SEND MATRIX".
3.  **Control**: The GUI prompts you with the correct Switch/Button combination for each operation (e.g., "Set SW to 011...").

---

## 5. Usage Guide (Defense Demo) / 使用指南（答辩演示）

### 5.1 Hardware Setup / 硬件设置
*   **Board**: EGO1 (Artix-7).
*   **Connection**: USB UART connected to PC.
*   **Clock**: 100 MHz System Clock.

### 5.2 Step-by-Step Demo / 分步演示

#### Scene 1: Basic Input & Storage (基础输入与存储)
1.  **Config**: SW=`000` (Input Mode).
2.  **Action**: On GUI, generate a 3x3 matrix and click **Send**.
3.  **Observe**: FPGA stores it in Slot 0. Terminal shows valid receipt.

#### Scene 2: Hardware Random Generation (硬件随机生成)
1.  **Config**: SW=`001` (Gen Mode).
2.  **Action**: On GUI, Click "FPGA AUTO-GEN" (Sends `M N Count` cmd).
3.  **Observe**: FPGA instantly generates matrices using LFSR. Verify by switching to Echo Mode (SW=`010`) to print them.

#### Scene 3: Matrix Multiplication (矩阵乘法)
1.  **Config**: SW=`011` (Op Mode).
2.  **Select**: Set Sub-mode SW to `011` (MatMult).
3.  **Action**: Press `BTN0`.
4.  **Result**: FPGA computes $A \times B$. GUI captures result and shows **"MATCH CONFIRMED"** in Green.

#### Scene 4: Convolution Accelerator (卷积加速)
1.  **Prep**: Reset (`BTN1`). Input a custom 3x3 Kernel via typical input mode.
2.  **Config**: SW=`011` (Op Mode) -> SW=`100` (Conv Mode).
3.  **Action**: Press `BTN0`.
4.  **Result**: FPGA processes the internal ROM image. Terminal outputs the 8x10 feature map. 7-Segment display shows **Cycle Count** (Software profiling).

---

## 6. Key Highlights for Q&A / 答辩 Q&A 亮点

*   **Q: How do you handle invalid inputs?**
    *   **A**: The `uart_cmd_parser` checks ranges (1-5 dimensions, 0-9 values). The FSM enters an Error State with a 10s auto-recovery timer.
*   **Q: Is the convolution real-time?**
    *   **A**: Yes, it uses a dedicated hardware pipeline, processing the image in minimal clock cycles, far faster than a microcontroller could.
*   **Q: How is the GUI verified?**
    *   **A**: The GUI implements a "Shadow Calculation" (Shadow Twin) model. It doesn't just display data; it mathematically verifies the FPGA's output logic.

---
*Generated for DL-Project Defense.*
