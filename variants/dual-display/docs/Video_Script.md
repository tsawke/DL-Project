# FPGA Matrix Calculator - Video Script (Synced to Beamer Slides)

**Legend:**
*   **[SLIDE-X]**: Display Beamer Slide X.
*   **[CAM-BOARD]**: Full screen camera view of EGO1 FPGA Board.
*   **[SCREEN-UI]**: Screen recording of Web Interface.
*   **[SPLIT]**: Split screen (Board Camera + UI).

---

## [SLIDE-1: Title Page] (0:00 - 0:20)

**Speaker**:
"Hello, this is the demonstration for the **FPGA-Based Matrix Calculator and CNN Accelerator**.
This is a System-on-Chip design implemented on the Xilinx Artix-7 EGO1 platform.
Our team consists of ***, ***, and *** from Southern University of Science and Technology."

---

## [SLIDE-2: System Architecture Overview] (0:20 - 0:50)

**Speaker**:
"Here is our modular SoC architecture.
At the center is `ctrl_fsm`, the system brain that orchestrates all operations.
We use a Dual-Port BRAM (`matrix_mem`) to store inputs, weights, and results.
The compute engines include a general-purpose Matrix ALU and the **CNN Accelerator (`conv2d`)**, which is the core innovation of this project.
The diagram on the right shows the top-level block connections."

---

## [SLIDE-3: Convolution Module Design] (0:50 - 1:30)

**Speaker**:
"Let's dive into the Convolution Module design.
The key architecture is the **Sliding Window** pipeline.
First, **Kernel Caching**: the 3x3 weights are loaded *once* into local registers, eliminating repeated RAM access.
Second, **Parallel MAC Units**: we perform multiply-accumulate operations in parallel, achieving single-cycle execution per window step.
The data path flows from ROM (holding the image), through a window buffer, into MAC units, and finally into an accumulator.
The diagram on the right illustrates this internal logic."

---

## [SLIDE-4: Data Flow & Control Scheme] (1:30 - 2:00)

**Speaker**:
"This slide explains the lifecycle of a command.
**Step 1 (Input)**: The PC sends an ASCII stream via UART. Our parser decodes it and writes the matrix to Memory Slot 0 or 1.
**Step 2 (Process)**: The FSM arbitrates the bus, triggers the `conv2d` accelerator, and writes the result to Slot 2.
**Step 3 (Output)**: The FSM reads the result from memory, formats it, and sends it back to the Web UI via UART TX.
Throughout this process, we use a Valid/Ready handshake protocol to ensure reliable data transfer."

---

## [SLIDE-5: Performance Optimization Strategy] (2:00 - 2:30)

**Speaker**:
"Now, performance optimization.
**Problem 1: Memory Bandwidth**. Repeatedly reading static weights slows down calculation.
**Solution**: Kernel Caching in registers reduces memory read operations by approximately 90%.
**Problem 2: Bus Contention**.
**Solution**: We leverage the Artix-7's True Dual-Port RAM, allowing simultaneous data pre-fetching and result writing.
The screenshot shows a comparison of before and after optimization."

---

## [SLIDE-6: LLM-Assisted Development Cycle] (2:30 - 3:00)

**Speaker**:
"Our development adopted a modern workflow: **Human Architect + AI Copilot**.
For **Code Reliability**, AI verified FSM state transitions to prevent deadlocks.
For **Documentation**, we used AI to auto-generate Verilog headers and JSDoc comments.
For **Debugging**, AI rapidly analyzed Vivado synthesis logs to help us fix timing violations.
The screenshot shows an example of this collaboration workflow."

---

## [SLIDE-7: Cycle Count Verification] (3:00 - 3:30)

**Speaker**:
"To verify hardware determinism, we compare theoretical and measured cycle counts.
Running at 100 MHz, the theoretical cycle count is approximately 2240.
The **measured cycle count is 2248**, yielding an error rate of less than 0.5%.
The photo on the right shows the hardware counter displayed on the 7-segment display of the EGO1 board."

---

## [SLIDE-8: Resource Utilization (Artix-7)] (3:30 - 4:00)

**Speaker**:
"Let's look at resource utilization.
The design is highly efficient, using less than 15% of the FPGA's programmable logic.
This leaves ample room for future expansion, such as larger neural networks or parallel cores.
Key resources used include LUTs for logic and control, BRAM for matrix memory, and DSP slices for MAC operations.
The Vivado utilization report is shown on the right."

---

## [SLIDE-9: Challenges & Robustness Solutions] (4:00 - 4:30)

**Speaker**:
"Here are the challenges we faced and our solutions.
**Issue 1: Timing Violations** causing display flicker. **Fix**: Implemented clock prescalers for the 7-segment driver.
**Issue 2: UART Instability** at high baud rates. **Fix**: Added 2-stage synchronization flip-flops to eliminate metastability.
**Issue 3: System Hangs** on invalid user input. **Fix**: Designed a hardware watchdog timer to reset the FSM after timeout."

---

## [SLIDE-10: Web Interface & Live Demo] (4:30 - 5:00)

**Speaker**:
"For the application development requirement, we built a modern Web UI.
Key features include:
**Shadow Verification**: The browser runs the same algorithm in JavaScript to verify FPGA output in real-time.
**Interactive Grid**: Visualizes matrix data dynamically.
**Now, let's move to the live demonstration.**"

---

## [LIVE DEMO SEGMENT] (5:00 - 6:30)

### Demo 1: Matrix Input & Calculation

**[SPLIT: Left=Board Camera, Right=Web UI]**

**Action**:
1.  Click **[INITIALIZE LINK]** on Web UI. Show "UPLINK ESTABLISHED".
2.  Set `SW[7:5]` to `000` (Input Mode). Press `S0`.
3.  In UI, set Dimensions to 3x3, click **[GENERATE GRID]**, fill values, click **[TRANSMIT DATA]**.
4.  **[CAM-BOARD]**: Point to flashing RX LED.

**Speaker**:
"I'm sending a 3x3 matrix to the FPGA. Watch the RX LED flash as data is received."

**Action**:
1.  Set `SW[7:5]` to `011` (Calc Entry) -> Press `S0`.
2.  Set `SW[7:5]` to `011` (MatMul) -> Press `S0`.
3.  Press `S0` (Auto-Select).

**Speaker**:
"The FPGA computes the result. The UI shows 'MATCH CONFIRMED' in green, meaning our JavaScript shadow verification passed."

### Demo 2: CNN Acceleration & Cycle Counter

**[CAM-BOARD: Close-up on 7-Segment Display]**

**Action**:
1.  Set `SW[7:5]` to `100` (Conv2D Mode) -> Press `S0`.
2.  Press `BTN0` (Start).

**Speaker**:
"Now, the CNN Accelerator. I select Conv mode and press Start.
Look at the 7-segment display — it shows **2248 cycles**, matching our theoretical analysis."

### Demo 3: Additional Features Showcase

**[SPLIT: Left=Board Camera, Right=Web UI]**

**Speaker**:
"Beyond convolution, our system implements several additional features:
First, **more calculation modes** — including matrix transpose, addition, and subtraction.
Second, **Quick Commands** via UART — one-click operations like CONV, RAND, and ECHO that bypass manual switch control.
And third, **bidirectional UART communication** at 115200 baud for real-time data exchange.
Let me quickly demonstrate each of these."

**Action** (快速展示，边操作边简短说明):
1.  Execute Transpose → "Here's transpose."
2.  Execute Addition → "Matrix addition."
3.  Click Quick Command `RAND` → "Random generation via Quick Command."
4.  Show TX/RX LED flashing → "And here you can see the UART activity."

---

## [SLIDE-11: Additional Features & Capabilities] (6:30 - 7:00)

**Speaker**:
"Beyond the core convolution accelerator, our system provides a rich set of operation modes.
As you can see in the UI, we support **Matrix Input**, **Random Generation** using a hardware RNG, **Echo/Display** for reading back memory slots, and multiple arithmetic operations including **Addition**, **Multiplication**, **Scalar Multiplication**, and **Transpose**.
All these operations are accessible both through physical switches and **Quick Commands** via UART, enabling rapid prototyping and testing."

---

## [SLIDE-12: Code Quality & Architecture] (7:00 - 7:30)

**Speaker**:
"Finally, let me highlight our code quality.
The project consists of **16 modular Verilog files**, each with a clear, single responsibility.
We follow a strict documentation standard — every module has a complete header describing its function, I/O ports, and timing characteristics.
All FSM states are clearly documented with inline comments explaining transitions and edge cases.
This makes the codebase maintainable and easy to extend for future development."

---

## [SLIDE-13: Thank You] (7:30 - End)

**Speaker**:
"In summary, this project demonstrates a complete, high-performance FPGA-based Matrix SoC with verified hardware acceleration, rich feature set, clean architecture, and a modern software frontend.
Thank you for your time."

---

## Operational Cheat Sheet
| Mode | SW[7:5] | Button |
|:---|:---|:---|
| Input Mode | `000` | S0 |
| Echo Mode | `010` | S0 |
| Calc Menu | `011` | S0 |
| -- MatMul | `011` (inside) | S0 -> S0 |
| -- Conv2D | `100` (inside) | S0 -> BTN0 |
| Return | Any | **S1** |
