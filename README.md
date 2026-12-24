# FPGA Matrix Calculator with CNN Accelerator

[Digital Logic](https://github.com/tsawke/Digital-Logic-2025Fall), CS207, Fall 2025. The project implements a matrix calculator and a convolutional neural network accelerator on a field-programmable gate array. The archived DL-Project.zip contains a runnable version with known limitations.

## 1. Overview

The **FPGA Matrix Calculator** is a hardware-accelerated system designed for high-performance matrix arithmetic and Convolutional Neural Network (CNN) feature extraction. Implemented on the **Xilinx Artix-7 (EGO1)** FPGA, it functions as a specialized System-on-Chip (SoC) governed by a central Finite State Machine (FSM).

The system seamlessly integrates hardware logic with a modern **Web-based GUI** via a custom UART protocol, enabling real-time control, data visualization, and automated verification.

---

## 2. Key Features

### Hardware Capabilities
*   **Matrix Arithmetic**: Supports Addition ($A+B$), Multiplication ($A \times B$), Scalar Multiplication ($k \times A$), and Transposition ($A^T$).
*   **CNN Accelerator**: Dedicated pipeline for 2D Convolution using a sliding window buffer, capable of processing images against custom kernels.
*   **True Random Generation**: Hardware LFSR (Linear Feedback Shift Register) for instant matrix population.
*   **Dynamic Memory Management**: Dual-port RAM architecture supporting multiple storage slots (Slot 0, Slot 1, Result).

### System Reliability
*   **Robust FSM**: A 30+ state controller ensures atomic operations and safe transitions.
*   **Auto-Recovery**: Integrated watchdog timer resets the system after 10 seconds of inactivity or error.
*   **Input Validation**: Hardware-level bounds checking for matrix dimensions (1-5) and values.

---

## 3. System Architecture

The design follows a modular architecture separating Control, Data Path, and I/O.

### 3.1 Top-Level Modules
*   **`matrix_calc_top`**: The SoC container connecting all sub-modules.
*   **`ctrl_fsm`**: The central brain. Decodes user inputs (`sw`, `btn`, `uart`) and orchestrates data flow between Memory and Compute units.
*   **`matrix_mem`**: Shared 16-slot memory (heap) for storing matrices.
*   **`matrix_op`**: The ALU (Arithmetic Logic Unit) executing standard matrix operations.
*   **`conv2d`**: The Accelerator unit. Reads from a fixed ROM image (`input_image_rom`) and applies a user kernel.
*   **`uart_rx` / `uart_tx`**: Physical layer drivers for Serial communication (115200 Baud, 8N1).

### 3.2 Data Flow
1.  **Input Phase**: Data arrives via UART or Random Generator -> Written to `matrix_mem` (Slot 0/1).
2.  **Compute Phase**: FSM fetches data -> ALU/Accelerator processes it -> Result written back to `matrix_mem` (Result Slot).
3.  **Output Phase**: FSM reads Result -> Formats to ASCII -> Sent via UART to GUI.

---

## 4. Hardware User Manual

### 4.1 Board configuration
*   **Target Board**: EGO1 (XC7A35T-1CSG324C)
*   **Clock**: 100 MHz
*   **Interface**: Micro-USB (UART)

### 4.2 Switch & Button Controls
The system uses `SW[7:5]` for both **Main Mode** selection and **Operation Type** selection (Context Sensitive).

| Component | Function | Description |
| :--- | :--- | :--- |
| **SW[7:5]** | **Main Mode Select** | *Select Mode -> Press BTN0* |
| `000` | Input Mode | Receive matrix data from GUI/UART. |
| `001` | Gen Mode | Fill slots with Random Numbers. |
| `002` | Echo Mode | Print stored matrices to Terminal. |
| `003` | **Calc Entry** | Enter Calculation Sub-menu. |
| `004` | Config Mode | System Configuration settings. |
| **SW[7:5]** | **Calc Sub-Mode** | *Active only after entering Calc Mode* |
| `000` | Transpose | $A^T$ |
| `001` | Addition | $A + B$ |
| `010` | Scalar | $k \times A$ (Use `SW[3:0]` for scalar value 0-9) |
| `011` | Multiply | $A \times B$ |
| `100` | Conv2D | Image Convolution |
| **BTN[0]** | **Confirm (S0)** | Execute selected command / Confirm selection. |
| **S6 (P15)** | **Hard Reset** | Main System Reset (Active Low). |

---

## 5. Software Guide (Web GUI)

The project includes a Google Chrome/Edge compatible Web Interface powered by the **Web Serial API**.

### 5.1 Launching the GUI
1.  Navigate to the `gui/` directory.
2.  Open `index.html` in a modern browser (or run `start_gui.bat`).
3.  Click **INITIALIZE LINK** and select your COM port (115200 Baud).

### 5.2 Features
*   **Matrix Grid**: Visual inputs for defining custom matrices.
*   **Shadow Verification**: The GUI performs a parallel calculation in JavaScript and verifies the FPGA's result.
    *   **GREEN Log**: "MATCH CONFIRMED" (Hardware is correct).
    *   **RED Log**: "MISMATCH" (Hardware/Communication error).
*   **Real-time Status**: Displays connection state and operation logs.

---

## 6. Build and Simulation

### 6.1 Prerequisites
*   Xilinx Vivado (2018.3 or newer recommended).
*   Correct `settings.json` configuration for your install path.

### 6.2 Automation Scripts
*   **`build.bat`**: Runs Synthesis, Implementation, and generates Bitstream.
*   **`program_fpga.bat`**: Programs the connected EGO1 board.
*   **`run_simulation.bat`**: Launches Vivado GUI for behavioral simulation.
*   **`clean.bat`**: Removes temporary build files.

---

## 7. Directory Structure

```
├── docs/               # Project Documentation & Manuals
├── assets/             # Images & Resources
├── rtl/                # Verilog Source Code
│   ├── ctrl_fsm.v      # State Machine
│   ├── conv2d.v        # CNN Accelerator
│   ├── matrix_op.v     # ALU
│   └── ...
├── tb/                 # Testbenches
│   └── tb_matrix_calc_top.v
├── gui/                # Web Interface
│   ├── index.html
│   ├── script.js
│   └── style.css
├── build.bat           # Build Automation
├── program_fpga.bat    # Programming Script
├── start_gui.bat       # Web Server Launcher
├── constraints.xdc     # Pin Mappings (EGO1)
├── settings.json       # Project Configuration
└── README.md           # Documentation
```