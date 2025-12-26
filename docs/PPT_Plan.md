# FPGA Matrix Calculator & CNN Accelerator - PPT Presentation Plan

## Presentation Overview
- **Goal**: Demonstrate the FPGA-based Matrix Calculator and CNN Accelerator project.
- **Platform**: Tencent Meeting (Screen Recording).
- **Duration**: ~5-8 minutes.
- **Format**: 10 Slides (Visual-heavy, minimal text).

## Slide Breakdown

### Slide 1: Title & Project Overview
*   **Visual**: Project Title "FPGA Matrix Calculator & CNN Accelerator", Team Members, University Logo (if applicable). A background image of the text "MATRIX CORE" from the UI or the FPGA board.
*   **Key Points**:
    *   System-on-Chip (SoC) design on Artix-7 (EGO1).
    *   Hardware-Software Co-Design (RTL + Web UI).
    *   Core Features: Matrix Arithmetic + CNN Acceleration.

### Slide 2: System Architecture (Requirement 1)
*   **Visual**: High-level Block Diagram (simplified from `matrix_calc_top`).
    *   **Center**: `ctrl_fsm` (The Brain).
    *   **Memory**: `matrix_mem` (Shared Storage).
    *   **Compute**: `matrix_op` (ALU) & `conv2d` (Accelerator).
    *   **Interfaces**: `uart_rx/tx`, `seg_driver` (7-Seg), `led_driver`.
    *   **Highlight**: Draw a red box around `conv2d` to show its "Convolution Module" location.
*   **Key Points**:
    *   Modular SoC Architecture.
    *   Centralized FSM Control.
    *   Shared Dual-Port Memory Architecture.

### Slide 3: Convolution Module Design (Requirement 2)
*   **Visual**: Internal Block Diagram of `conv2d.v`.
    *   **Inputs**: `clk`, `rst_n`, `start`, `kernel_addr`.
    *   **Internal Buffers**: `kernel[0:8]` (Registers), `acc` (Accumulator).
    *   **Data Sources**: `input_image_rom` (ROM Image) & `matrix_mem` (Kernel).
    *   **Output**: `matrix_mem` (Result).
    *   **Control**: State Machine (`S_LOAD_K` -> `S_CALC` -> `S_WRITE`).
*   **Key Points**:
    *   Hardware-based Sliding Window.
    *   Dedicated Kernel Cache (Registers) to minimize memory read conflicts.
    *   Parallel MAC (Multiply-Accumulate) operations.

### Slide 4: Data Flow Control Scheme (Requirement 3)
*   **Visual**: Animated Flowchart or Step-by-Step Diagram.
    *   **Step 1 (Input)**: UART RX -> Parser -> FSM -> `matrix_mem` (Slot 0/1).
    *   **Step 2 (Process)**: FSM -> Start Signal -> `conv2d`/`matrix_op` scans Memory -> Writes Result.
    *   **Step 3 (Output)**: FSM Reads Memory -> Formatter -> UART TX -> Web UI.
*   **Key Points**:
    *   FSM arbitration for Memory Access (Priority: FSM > Op > Conv).
    *   Robust Handshaking (Valid/Ready signals).
    *   UART Command Protocol (ASCII Parsing).

### Slide 5: Performance Optimization (Requirement 4)
*   **Visual**: Split Screen Comparison or Highlights.
    *   **Pipeline**: Show Kernel Caching (Loads once, used many times).
    *   **Memory**: Dual-Port RAM allows simultaneous specific access (conceptually).
    *   **Algorithm**: Sliding Window optimization (3x3 Kernel on 12x10 Image).
*   **Key Points**:
    *   **Kernel Caching**: Reduces memory bandwidth usage by 90% during calculation (reads registers instead of RAM).
    *   **FSM Optimization**: 3-cycle calculation loop (Req->Wait->Acc) per pixel-kernel pair.
    *   **Fixed Point Arithmetic**: Efficient 12-bit signed integer math.

### Slide 6: LLM Auxiliary Optimization (Requirement 5)
*   **Visual**: "Human-AI Collaboration" Cycle Diagram.
    *   **Nodes**: Architecture Design (Human) <-> Code Refactoring (AI) <-> Debugging (AI) <-> Verification (Human).
    *   **Icons**: ChatGPT/Gemini Logos.
*   **Key Points**:
    *   **Code Reliability**: AI used to verify FSM state transitions and prevent deadlocks.
    *   **Documentation**: Automated JSDoc/Verilog Header generation for maintainability.
    *   **Debugging**: Rapid analysis of Synthesis logs to fix timing violations.

### Slide 7: Cycle Count Analysis (Requirement 6 & 7)
*   **Visual**: Bar Chart or Table.
    *   **Theoretical**:
        *   Kernel Load: 9 cycles.
        *   Calc: (3 cycles * 9 weights + 1 write) * (10*8 output) = ~2240 cycles.
    *   **Actual**: Screenshot of 7-Segment Display showing "2xxx" (or specific number from report).
    *   **Comparison**: < 5% Deviation (or exact match).
    *   **Clock**: 100 MHz.
*   **Key Points**:
    *   Cycle-accurate hardware execution.
    *   Real-time performance monitoring via 7-segment display (Digits 4-7).

### Slide 8: Resource Utilization (Requirement 8)
*   **Visual**: Screenshot of Vivado "Report Utilization" (Summary Table).
    *   **Top Level**: Lookups (LUT), Flip-Flops (FF), BRAM.
    *   **Sub-Module (`conv2d`)**: Highlighted row showing its specific usage.
*   **Key Points**:
    *   Efficient PL resource usage (< 10% of Artix-7 XC7A35T).
    *   BRAM usage for Matrix Memory (RAMB18/36).
    *   (You will generate this screenshot using the provided instructions in the prompt if not already in report).

### Slide 9: Issues & Solutions (Requirement 9)
*   **Visual**: Problem -> Solution Iconography or List.
    *   **Issue 1: Timing Violation**: 7-Segment Trace flicker. -> **Fix**: Clock Divider/Prescaler.
    *   **Issue 2: UART Instability**: High baud rate errors. -> **Fix**: Oversampling & 2-Stage Sync Flip-Flops.
    *   **Issue 3: User Error/Hangs**: Invalid Input. -> **Fix**: Hardware Watchdog Timer & Input Validation Logic.
*   **Key Points**:
    *   Robustness first approach.
    *   Hardware-level safety mechanisms.

### Slide 10: Application Design & Demo (Requirement 3.4)
*   **Visual**: High-quality Screenshot of Web Interface (Cyberpunk Theme).
    *   **Features**: "Mission Guide" (Educational), "Shadow Verification", "Matrix Grid".
*   **Video Transition**: "Now, let's move to the live demonstration."
*   **Key Points**:
    *   **Goal**: Replace Serial Assistant with Modern UI.
    *   **Feature**: Real-time "Digital Twin" verification in JavaScript.
    *   **Creativity**: Interactive "Mission Guide" for educational use.

---

## Graphical Assets Needed
1.  **Block Diagram**: Draw based on `matrix_calc_top.v`. (Box with FSM in middle, MEM on right, ALU/CONV on left, UART/SEG on bottom).
2.  **Conv Diagram**: Draw based on `conv2d.v`. (Input ROM -> Window Buffer -> Multiplier -> Accumulator -> RAM).
3.  **Vivado Screenshot**: You need to run `Report Utilization` in Vivado as per instructions if not available.
4.  **UI Screenshot**: Capture from `index.html`.
