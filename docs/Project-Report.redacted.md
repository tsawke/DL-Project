# FPGA Matrix Calculator & CNN Accelerator - Project Report

[DL-Project Github](https://github.com/tsawke/DL-Project.git)

## 1. Developer Information

| Student ID | Name | Responsibilities | Contribution % |
| :--: | :--: | :--: | :--: |
| *** | *** | **System Integration & Full-Stack Application**: Designed the complete System Architecture (`matrix_calc_top`) and Main FSM. Developed the **Web-based GUI** with Shadow Verification. Implemented build automation (`build.bat` with color output) and reliability modules. | 33.33% |
| *** | *** | **Algorithm Accelerator & Computation Core**: Implemented `matrix_op`, `matrix_mem`, `conv2d.v`, and FSM Computation states. Focused on the core arithmetic datapath and memory architecture. | 33.33% |
| *** | *** | **Hardware Interface & I/O**: developed the Random Number Generator (`rng.v`), low-level UART Stack (`uart_rx/tx`) and **Enhanced Display Drivers** (`seg_driver` with cycles display, `uart_display` with full matrix echo). | 33.33% |

---

## 2. Development Schedule & Implementation

### 2.1 Schedule & Implementation History
Based on the Git commit log:

| Date | Keyword/Commit | Task Description |
| :--- | :--- | :--- |
| **Nov 23 - Nov 24** | `Initial commit` | **Project Initialization**: Repository setup and initial file structure creation. |
| **Dec 09** | `Init the proj` | **Architecture Definition**: Defined system boundaries and module headers. |
| **Dec 10 - Dec 11** | `matrix_op`, `fix conv` | **Core RTL Implementation**: Completed Matrix Memory, ALU arithmetic, and initial Convolution logic. Fixed critical logic bugs (128->1024 depth). |
| **Dec 19** | `basic sim` | **Simulation Phase**: Verified basic arithmetic operations in behavioral simulation. |
| **Dec 20** | `complete proj base` | **System Integration**: Merged modules into the Top Level; completed the "Base Project" for hardware testing. |
| **Dec 21** | `init-gui` | **Application Development**: Initialized the Web Serial GUI for browser-based control. |
| **Dec 23** | `Optimize` | **Optimization**: Added Pipelining to Conv2D, improved FSM efficiency. |
| **Dec 25-26** | `Echo`, `Cycles`, `Final` | **Final Polish**: Implemented Full Matrix Echo, 7-Segment Cycle Count Display, Build System Coloring, and Final Verification. |

### 2.2 Version History

**Repo**: https://github.com/tsawke/DL-Project.git

December 20-23, 2025. The team added the initial interface, revised the project structure, updated comments and corrected typos.

November 23-December 19, 2025. The team set up the project and revised matrix operations, convolution and simulation support.

---

## 3. System Architecture Design

### 3.1 Overview
![image-20251226032256110](./assets/image-20251226032256110.png)

![image-20251226035846030](./assets/image-20251226035846030.png)

The system follows a **System-on-Chip (SoC)** architecture, centralized around a complex Finite State Machine (FSM). Unlike simple combinational circuits, this design decouples **Control** (FSM), **Datapath** (ALU/CNN), and **Storage** (Dual-port RAM), allowing for scalable and complex operations.

### 3.2 Key Modules
1.  **Controller (`ctrl_fsm.v`)**: The "brain" of the system. It manages 60+ states to handle user input, decode commands, manage memory arbitration, and dispatch tasks to computation units. Now includes dedicated logic for **Matrix Echo** and **Auto-Select**.
2.  **Storage (`matrix_mem.v`)**: A 128-slot (4096-word) memory system. It serves as the data exchange hub between the UART, ALU, and CNN accelerator.
3.  **Compute Units**:
    *   **ALU (`matrix_op.v`)**: Handles standard arithmetic ($A+B, A \times B, A^T$).
    *   **CNN Accelerator (`conv2d.v`)**: A specialized hardware pipeline for image convolution.
4.  **I/O Subsystem**:
    *   **UART**: High-reliability generic UART with oversampling.
    *   **Display**: Multiplexed 7-segment driver now capable of displaying **Computation Cycles** for performance monitoring.

---

## 4. Open Source & AI Assistance

### 4.1 Open Source Resources
*   **UART Modules**: We referenced standard open-source UART implementations (OSD335x / Opencores) to understand the 8N1 protocol state machine (Start, Data, Stop bits). This helped ensure robust serial communication at 115200 baud.
*   **Web Serial API**: The GUI leverages the open standard Web Serial API documentation (MDN) to enable driverless browser-to-FPGA communication.

### 4.2 AI in Development
**AI Tool Used**: ChatGPT 5.2 Thinking, Gemini 3 Pro, Gemini 3 Pro (High, Antigravity), Claude Opus 4.5 (Thinking, Antigravity), GPT-5.1-codex-max (cursor), e.t.c..

The development process adopted a **Human-AI Collaboration** model:

1.  **Manual Foundation**: The core architecture, critical datapath design, and initial module interfaces were manually defined by the team to ensure reliability and architectural correctness.
2.  **Collaborative Refactoring**: AI was used to refactor the Verilog code for consistency. It unified indentation, standardized naming conventions (e.g., `_n` suffixes for logic), and optimized `always` block structures.
3.  **Documentation**: AI assisted in generating detailed JSDoc and Verilog headers, ensuring every module and function was clearly documented in English.
4.  **Work Merging**: AI helped resolve merge conflicts when combining work from different members, ensuring the top-level module correctly instantiated sub-modules with updated port definitions.
5.  **AI-Based Debugging**: When synthesis failed (e.g., duplicate `case` statements or timing loops), we pasted error logs to the AI, which identified syntax errors and proposed fixes (e.g., removing redundant state definitions).

**Prompts Used (Example)**:

*   *"Optimize this FSM state logic for readability without changing functionality."*
*   *"Your frontend still isn’t parsing the output/result matrix correctly—it’s still picking up the echoed core matrix. Please make sure the frontend extracts only the result matrix (and ignores any echoed core matrices)."*
*   *"Go through the entire project and improve the English-only comments and formatting file by file, adding clearer and more helpful annotations where needed, without changing any actual code logic or behavior."*

---

## 5. Bonus Implementation

### 5.1 Output Alignment (UART Display)
![image-20251226033410343](./assets/image-20251226033410343.png)

We implemented a sophisticated `uart_display.v` module that handles **Output Alignment**.
*   **Design**: Instead of streaming raw numbers, the module buffers the data and adds dynamic space padding based on the number of digits.
*   **UX**: This ensures that when printing matrices, columns align visually, acting like a `printf("%4d", val)`, greatly enhancing readability.

### 5.2 Parameter Configuration
We implemented a dedicated **Config Mode** (`SW[7:5]=100`).
*   **Input Format**: Enter 4 values sequentially via UART: `max_mat val_min val_max timer`
*   **Features**:
    1.  **Max Matrices per Size** (1-5): Limits how many matrices of the same dimensions can be stored.
    2.  **Random Value Min/Max** (signed 12-bit): Sets the range for random matrix generation, supports negative values.
    3.  **Watchdog Timeout** (5-15s): Clamped to safe range to prevent accidental lockout.
*   **Logic**: All values are applied atomically in `S_CFG_APPLY` and persisted in FSM registers until reset.

### 5.3 CNN Accelerator
We implemented a hardware **2D Convolution Accelerator** (`conv2d.v`).
*   **Pipeline**: The module reads a 10x12 image from a dedicated ROM (`input_image_rom.v`).
*   **Sliding Window**: It buffers a 3x3 window of pixels and performs parallel Multiply-Accumulate (MAC) operations against a user-defined Kernel.
*   **Performance**: It processes one pixel per clock cycle after the pipeline fills, demonstrating the massive parallelism advantage of FPGAs over sequential CPUs. (See attached PPT/Video for demo).
*   **Update**: We added **Performance Monitoring**, displaying the real-time cycle count on the 7-segment display (Digits 4-7) after convolution completes.

### 5.4 Application Development (Web GUI)
We moved beyond simple LEDs and developed a full-stack **Web Application**.
*   **Tech Stack**: HTML5, CSS3 (Modern Flexbox/Grid), Vanilla JavaScript (ES6+).
*   **Connectivity**: Uses **Web Serial API** to talk directly to the FPGA via USB.
*   **Shadow Verification**: The App includes a JavaScript "Digital Twin" of the FPGA. It calculates the expected result locally and compares it with the FPGA's UART output, flashing **GREEN** for a match and **RED** for a mismatch.
*   **Reliability**: The frontend now smartly filters **Matrix Echo** data to prevent false verification errors, ensuring only the final result is checked.

---

## 6. Issues & Summary

### 6.1 Challenges & Solutions
1.  **Timing Violations**: Initially, the 7-segment driver caused setup timing violations.
    *   *Solution*: Reduced the refresh frequency using a clock divider (`refresh_cnt[17:15]`), achieving ~381 Hz per digit refresh rate, which is flicker-free for human vision.
2.  **UART Synchronization**: At high speeds (115200 baud), data occasionally corrupted due to metastability.
    *   *Solution*: Implemented mid-bit sampling (at `CLKS_PER_BIT / 2`) and a 2-stage synchronizer flip-flop (`rx_sync_1/2`) to prevent metastability on the asynchronous RX input.
3.  **FSM Deadlocks**: The system would sometimes hang if the user provided incomplete input.
    *   *Solution*: Implemented a hardware **Countdown Timer** (`countdown_timer.v`). Configurable timeout (5-15s) auto-resets to Main Menu on expiry.

### 6.2 Summary
This project successfully demonstrated the power of FPGAs in handling parallel tasks. By combining a robust RTL core with a modern Web Interface, we created a system that is not only functional but also user-friendly. Key features include: **Matrix Echo** for WYSIWYG data verification, **Cycle Count Display** for real-time performance monitoring, and a **Colorized Build System** for streamlined development. The CNN accelerator highlights the potential of FPGAs in Edge AI applications. The Human-AI collaboration significantly accelerated debugging and documentation, allowing the team to focus on high-level architecture validation.
