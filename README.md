# DL-Project

**English – What this project actually asks you to do**

I’ll split it into **core tasks (must-do)**, **extra/bonus functions**, and **final deliverables**. 

---

### 1. Overall goal

Design and implement **an FPGA-based matrix calculator** which:

* Uses **switches + buttons + UART** on the dev board for interaction (keyboard/VGA as backup if UART not done). 
* Supports **matrix input / generation / display / operations**, default max size **5×5**, element default range **0–9**. 

At power-up, show a **main menu** to choose modes:

1. matrix input & storage
2. matrix generation & storage
3. matrix display
4. matrix operations 

---

### 2. Core functions you must implement

#### (A) Input & Output logic

1. **Input side** 

   * Use **switches + buttons** to select mode / confirm actions.
   * Use **UART sending window** to type:

     * matrix dimensions
     * matrix elements
     * other needed numbers (like number of matrices to generate).
   * If no UART, you may simulate input by keyboard (no penalty).

2. **Output side** 

   * **LED + 7-segment**:

     * LED indicates error (on = error, off = OK).
     * 7-segment shows countdown and operation type.
   * **UART receive window**:

     * displays stored matrices, operands and results in clear text format
       (elements separated by spaces, rows by line breaks).

---

#### (B) Matrix input, random generation and storage

1. **Manual matrix input & checking** 

   * User UART input:

     1. first input `m`, then `n`,
     2. then input `m×n` elements in row-major order.
   * You must check:

     * `1 ≤ m,n ≤ 5`, else light error LED and re-input.
     * elements within allowed range (default 0–9, or configurable range).
     * number of elements:

       * **Too few**: fill missing tail elements with 0.
       * **Too many**: ignore extras.

2. **Random matrix generation** 

   * User inputs: `m n number_of_matrices` (e.g., `1 3 2` = two 1×3 matrices).
   * Circuit generates random elements (NOT monotonic sequence) to fill those matrices.

3. **Matrix storage management** 

   * The system can hold up to **x matrices per specification** (same `m×n`), default `x = 2`.
   * If more are created:

     * New matrices with same size **overwrite old ones** of that size, in a round-robin way (e.g., A,B exist; new C overwrites A; new D overwrites B).
   * You need some **numbering scheme** for matrices (IDs assigned by system, not user).

---

#### (C) Matrix display

* Be able to output any stored matrix **clearly**, e.g.: 

  ```text
  4 5 6
  7 8 9
  ```

* When multiple matrices are displayed at once, you should print them top-to-bottom in order.

---

#### (D) Matrix operations (core calculator)

You must support at least:

* **Transpose**, **addition**, **scalar multiplication**, **matrix multiplication**
* **Convolution** is bonus (extra), not mandatory. 

Workflow:

1. **Select operation type** using switches, confirm with a button.

   * Show type on 7-segment:

     * T (transpose), A (add), B (scalar), C (multiply), J (convolution). 

2. **Show stored matrix list** via UART: total count and each spec as `m*n*x`.

   * Only list specs whose count `x > 0`. 

3. **Operand selection**

   **Mode 1 – Manual selection** 

   * User:

     1. inputs operand dimensions `m`,`n`;
     2. system prints all matrices matching that size and their indices;
     3. user chooses matrix number as operand;
     4. system prints chosen operand.
   * Depending on operation:

     * transpose: choose 1 matrix.
     * addition / multiplication: choose 2 matrices.
     * scalar multiplication: choose matrix then input scalar with switches + confirm button.

   **Mode 2 – System random selection** 

   * System auto-picks operands that satisfy operation rules.
   * For scalar multiplication, randomly generate scalar `0–9`.
   * System prints chosen operands (e.g. show A first then B for `A×B`).

4. **Operand legality checking + countdown mechanism** 

   * You must check dimension rules:

     * A + B: same size.
     * A(m×n) × B(n×p): inner dimensions equal, etc.
   * If operands OK → go to calculation.
   * If not OK:

     * Turn on error LED.
     * Start a configurable **countdown** (default 10 s, adjustable 5–15 s at run-time).

       * If new operands are fully re-entered & confirmed before timeout:

         * If now OK → calculate.
         * If still illegal → repeat error + countdown.
       * If timeout with incomplete input → current try invalid, user must re-enter.

5. **Implement the operations and print results** 

   * Transpose: `m×n` → `n×m`, print by rows.
   * Addition: element-wise sum.
   * Scalar multiplication: every element × scalar.
   * Matrix multiplication: standard triple-loop definition.

---

### 3. Additional / bonus functions

These are **extra points**, not strictly mandatory but important for a high score.

#### (A) Pretty aligned output

* Make UART output **column-aligned** like a neat table so numbers line up even with different widths (see example on page 13). 

#### (B) Runtime configuration

Provide a way to **modify parameters without re-synthesizing**: 

* Max number `x` of matrices per spec (default 2, e.g. can be set to 5).
* Element valid range (default 0–9; can be changed to e.g. −3 to 20).

#### (C) Convolution module (big bonus)

* Follow the convolution example on **page 15**: input image (m×n), kernel (a×b), stride 1; slide kernel and do multiply-accumulate to generate output matrix. 

* You are **given** a hard-coded 10×12 input image as a ROM in Verilog (code on pages 16–17). You must: 

  * Use that ROM as the input image.
  * Let the user input a **3×3 convolution kernel** at demo time.
  * Stride = 1 → output size 8×10. 

* On-site test requirements:

  1. When kernel is entered, immediately start convolution and **count clock cycles**.
  2. After done:

     * print output matrix via UART;
     * show total cycle count on 7-segment. 

#### (D) UI design (software side)

* Optionally design a **PC UI** (Python / Java, etc.) to improve user experience, while keeping FPGA UART protocol compatible. 

---

### 4. Final PPT + video requirements

You must also prepare **≤10-page PPT** and a **screen-recorded explanation video** (via Tencent Meeting) and upload them. 

PPT must include (no Vivado auto schematics screenshots; draw your own): 

1. Simplified system architecture block diagram, showing convolution module & I/O ports.
2. Design diagram of convolution module.
3. Data-flow control scheme.
4. Performance optimization strategies (if any).
5. Effect of using LLM to help optimization (if any).
6. Theoretical cycle count analysis.
7. Comparison of real cycle counts + actual clock frequency.
8. Resource usage report for whole project and convolution module (Vivado “Report Utilization”).
9. Problems encountered + how you solved them.

---

### 5. In one sentence: what you need to deliver

> An FPGA project that behaves like a **mini OS for matrices** (input/generate/store/display/operate), with solid error handling and configuration, **plus** a convolution accelerator and clean documentation (PPT + video), and optionally a nice PC UI.

---

---

**中文 – 这门课的 Project 实际要你做什么**

我也按“必做 / 选做 / 交付物”来帮你理一遍。

---

### 1. 总体目标

做一个基于 **FPGA 的矩阵计算器**，能够：

* 用开发板上的 **拨码开关 + 按键 + 串口(UART)** 完成交互（没做 UART 可以用键盘 / VGA 替代，不扣分）。
* 支持 **矩阵输入、随机生成、显示、各种矩阵运算**，默认最大矩阵尺寸 **5×5**，默认元素范围 **0–9**。

上电后先显示一个 **主菜单**，可以选：
1）矩阵输入与存储
2）矩阵生成与存储
3）矩阵显示
4）矩阵运算 

---

### 2. 你必须完成的核心功能

#### （A）输入 & 输出

1. **输入** 

   * 拨码开关 + 按键：选择模式、确认操作。
   * 串口发送窗口：输入

     * 矩阵行列数
     * 矩阵元素
     * 以及生成矩阵数量等信息。
   * 没做 UART 时，可以用键盘模拟输入（不扣分）。

2. **输出** 

   * **LED + 数码管**：

     * LED 亮表示出错，灭表示当前没有错误。
     * 数码管显示倒计时和运算类型。
   * **串口接收窗口**：

     * 用来显示：矩阵列表、选中的操作数、运算结果，以“空格分隔元素、换行分隔行”的形式。

---

#### （B）矩阵输入、随机生成、存储管理

1. **手动输入矩阵并校验** 

   * 用户串口依次输入：`m` → `n` → `m×n` 个矩阵元素（按行从左到右）。
   * 系统检查：

     * 行列是否在 1–5 范围内；超出则亮错误灯，要求重输。
     * 元素是否在合法范围（默认 0–9，或之后配置的范围）。
     * 元素个数是否刚好：

       * **不足**：按顺序填入已有的，剩下尾部元素补 0。
       * **超出**：只取前面 `m×n` 个，多余丢弃。

2. **根据规格随机生成矩阵** 

   * 用户输入：`m n 数量`，如 `1 3 2` 表示生成两个 1×3 的矩阵。
   * 电路产生真正“看起来随机”的元素（不能简单递增/递减）来填充这些矩阵。

3. **矩阵存储策略** 

   * 系统按矩阵规格（同样的 `m×n`）存储，**每种规格最多 x 个矩阵**（默认 `x = 2`）。
   * 超出时，新矩阵会 **覆盖同规格的旧矩阵**（如已存 A、B，再输入 C 覆盖 A，再输入 D 覆盖 B）。
   * 需要你自己设计矩阵编号方式（由系统编号，不让用户自己起名字）。

---

#### （C）矩阵显示

* 能够把任意存储的矩阵以清晰格式输出，例如：

  ```text
  4 5 6
  7 8 9
  ```

* 如果一次显示多张矩阵，要从上到下依次输出，结构清楚。

---

#### （D）矩阵运算（计算器的核心）

系统至少要支持：

* **转置、加法、数乘、矩阵乘法**
* **卷积** 是加分项（不是硬性必做）。

运行流程：

1. **选择运算类型**：用拨码开关选，按键确认。

   * 数码管显示运算类型：

     * 转置 T，加法 A，数乘 B，矩阵乘法 C，卷积 J。

2. **显示当前矩阵库存信息**：串口输出

   * 矩阵总数
   * 各种规格的统计 `m*n*x`，只显示 x>0 的规格。

3. **选择操作数**

   **方式一：用户手动选** 

   * 用户输入目标规格 `m`、`n`；
   * 系统列出这个规格下的所有矩阵及编号；
   * 用户输入编号选择操作数；
   * 系统再把选中的矩阵打印出来确认。
   * 不同运算需要：

     * 转置：选 1 个矩阵。
     * 加法 / 乘法：选 2 个矩阵。
     * 数乘：先选矩阵，再用拨码输入一个标量，按键确认。

   **方式二：系统自动随机选** 

   * 系统从当前存储的矩阵中自动挑出满足运算条件的一组；
   * 数乘时随机生成 0–9 的标量；
   * 选完以后，顺序把操作数显示出来（比如 A×B 就先输出 A 再输出 B）。

4. **检查维度合法 + 倒计时重试机制** 

   * 检查如：

     * A+B 必须同型；
     * A(m×n)×B(n×p) 要求 n 一致，等等。
   * 如果合法 → 进入运算阶段。
   * 不合法：

     * 点亮错误灯；
     * 启动一个可配置的 **秒级倒计时**（默认 10s，可在 5–15s 范围内动态修改）。

       * 若在倒计时结束前重新完整输入新操作数：

         * 若合法 → 运算。
         * 若仍不合法 → 再次错误 + 倒计时。
       * 若倒计时结束时输入未完成 → 本次输入作废，需重输。

5. **完成运算并输出** 

   * 转置：m×n → n×m，按行输出。
   * 加法：对应元素相加。
   * 数乘：全部元素乘以标量。
   * 矩阵乘法：按标准公式实现，输出结果矩阵并串口打印。

---

### 3. 选做 / 加分内容

#### （A）更漂亮的对齐输出

* 串口显示时尽量做成**按列左对齐**的“表格”效果，数字长短不同也能对齐（示例在第 13 页）。

#### （B）运行时可配置参数

要提供一种方式在系统运行时修改：

* 每种规格矩阵的最大个数 x（默认 2，可设为 5 等）。
* 元素允许的数值范围（默认 0–9，可改成 −3~20 等）。

#### （C）卷积模块（大头加分项）

* 参考 **第 15 页** 的示意图：输入图像 m×n，卷积核 a×b，步长 1，滑动卷积得到输出矩阵。

* 文档已给出一个 **10×12 输入图像 ROM** 的 Verilog 代码，你要：

  * 用这个 ROM 作为输入图像；
  * 现场由用户输入一个 3×3 卷积核；
  * 步长 1 → 输出矩阵大小为 8×10。

* 现场测试要求：
  1）卷积核输入完成后立即开始计算，并 **统计时钟周期数**；
  2）计算结束后：

  * 串口输出结果矩阵；
  * 数码管显示总时钟周期数。

#### （D）UI 设计（软件端）

* 可以额外用 Python / Java 等做一个 **上位机图形界面**，改善体验；
* 但电路仍需兼容串口助手那套交互格式。

---

### 4. 需要交的 PPT + 视频

必须准备一份 **不超过 10 页** 的 PPT 和一个用腾讯会议录制的 **讲解视频** 并上传。

PPT 内容要包括（不能直接截 Vivado 结构图，要自己画）：

1. 系统整体架构简图，标出卷积模块与 I/O 位置。
2. 卷积模块的结构设计图。
3. 数据流控制方案。
4. 性能优化思路（如果有）。
5. 借助大模型（LLM）优化的效果分析（如果有）。
6. 理论时钟周期数分析。
7. 实测周期数与实际工作频率对比。
8. 整体工程和卷积模块的资源占用报告（Vivado Report Utilization）。
9. 遇到的问题和解决办法。

---

### 5. 一句话总结

> 你要交的是：一个能在 FPGA 上“输入 / 生成 / 存储 / 显示 / 运算矩阵”的小系统，带完善的错误与配置机制，最好再加一个卷积加速模块和整套文档（PPT+视频），外加的话可以做一个好用的 PC UI。

如果你愿意，我可以下一步帮你把这些需求拆成更细的“模块清单 + 开发路线图”，方便直接按步骤实现。



**English Answer**

To finish this *Architecture Design Document*, you basically need to do three things:

1. describe all I/O devices you use,
2. describe your module structure,
3. give your FSM (states + state diagram). 

Below is a **concrete “how-to” plan** tailored for your **FPGA Matrix Calculator**.

---

## Overall plan

1. **Part 1 – I/O devices**

   * Put a board picture and mark where each switch, button, LED, 7-seg, UART pins are.
   * Write short text descriptions for each I/O and how your system uses it.

2. **Part 2 – Structure**

   * Draw a **block diagram** of your whole circuit (top module + submodules + connections).
   * Make a **table of modules**: name, inputs, outputs, function.
   * This part is like your “system architecture”.

3. **Part 3 – FSM**

   * List all states of your control logic (main controller).
   * Draw a **state transition diagram** showing how states change with user operations / flags.

You can fill the document part by part following this.

---

## Part 1 – Input/Output devices

The document asks you to: 

* Mark positions of input / output devices on the board image.
* Attach explanations for each device in your system.

### Step 1: Choose your actual I/O list

Based on your project requirement (matrix calculator), you likely have:

* **Input devices**

  * **Switches (SW)**

    * Choose a few bits to select mode / operation type.
    * Example:

      * `SW[2:0]`: select main function

        * 000: Matrix input
        * 001: Matrix random generation
        * 010: Matrix display
        * 011: Matrix operation
        * 100: Parameter configuration
  * **Buttons (BTN)**

    * For “confirm / start / reset / next step”.
    * Example:

      * `BTN0`: confirm current selection / input
      * `BTN1`: reset system
  * **UART RX**

    * Input from PC: matrix dimensions, elements, number of matrices, configuration parameters.

* **Output devices**

  * **LEDs**

    * One LED for “error indicator”.

      * `LED0`: 1 = illegal input / state error, 0 = normal.
    * Optional: more LEDs for debug or “matrix created” indicator.
  * **7-segment display (7-seg)**

    * Show **operation type** (T/A/B/C/J etc.) and **countdown time**.
    * Example:

      * `7seg[7:0]` + `7seg_sel[3:0]` (depends on board).
      * Use one digit showing remaining seconds, another digit showing operation type.
  * **UART TX**

    * Output to PC:

      * matrix list
      * selected operands
      * calculation results
      * convolution results and cycle count (if you implement convolution).

### Step 2: Put this into the document

1. Insert the **board picture** (from lab manual or board manual).
2. On the picture, use arrows/text boxes to mark:

   * SW group
   * BTN group
   * LED group
   * 7-seg area
   * UART pins (or USB-UART interface).
3. Write a short **subsection** like:

> **Input devices**
>
> * `SW[2:0]`: Select system working mode (matrix input / random generation / display / operation / configuration).
> * `BTN0`: Confirm the current choice or start the operation.
> * `BTN1`: System reset.
> * `UART_RX`: Receive matrix dimensions, elements, and configuration parameters from PC.

> **Output devices**
>
> * `LED0`: Error indicator (lights when illegal input / operation).
> * `7-segment`: Display operation type and countdown timer value.
> * `UART_TX`: Display stored matrices, operands, and operation results in text format.

This exactly matches the style of the Rock-Paper-Scissors example, just with your own content. 

---

## Part 2 – Project structure

The doc requires: 

* A **circuit structure diagram**

  * showing top-level module and submodules, their I/O ports and relationships
  * **Do NOT** use Vivado auto-generated diagram.
* A **table** explaining each module: name, inputs, outputs, function.

### Step 1: Decide your module list

For the matrix calculator, a reasonable module decomposition is:

1. **Top module** `matrix_calc_top`

   * Connects board I/O (SW, BTN, LED, 7seg, UART).
   * Instantiates all submodules.

2. **UART interface modules**

   * `uart_rx` – receive characters & commands from PC
   * `uart_tx` – send formatted text back to PC

3. **Command parser & text formatter**

   * `uart_cmd_parser` – decode UART input into: mode, matrix specs, elements, configuration.
   * `uart_display` – convert internal data (matrices, numbers) into text stream for `uart_tx`.

4. **Matrix storage manager**

   * `matrix_mem` – RAM / registers storing matrices by (m, n, index).
   * Handles “overwrite when full” rule (round-robin per size).

5. **Random number generator + random matrix generator**

   * `rng` – LFSR-based pseudo-random generator.
   * `rand_matrix_gen` – uses `rng` to fill matrix elements.

6. **Matrix operation unit (ALU)**

   * `matrix_op` – includes: transpose / add / scalar multiply / multiply.
   * Inside it, you may split further:

     * `transpose_unit`
     * `add_unit`
     * `scalar_mult_unit`
     * `matmul_unit`

7. **Convolution module** (if you plan to implement)

   * `conv2d` – reads the ROM image, takes a 3×3 kernel, outputs 8×10 result + cycle count.

8. **Control FSM (main controller)**

   * `ctrl_fsm` – main state machine: handles menu, input flow, operand selection, countdown, operation start/end.

9. **Timer / countdown module**

   * `countdown_timer` – provides 1 Hz tick and maintains countdown value for display & timeout logic.

10. **Display controller**

    * `seg_driver` – drive 7-seg from internal numeric values.
    * Possibly a small `led_driver`.

You don’t *have* to split exactly like this, but it is a good, clear structure.

### Step 2: Draw the block diagram

On a page, draw boxes and arrows:

* One big box: **`matrix_calc_top`**

  * On the left: inputs

    * `SW`, `BTN`, `UART_RX`
  * On the right: outputs

    * `LED`, `7SEG`, `UART_TX`

Inside:

* `ctrl_fsm` at center (controller).
* Connect it to:

  * `uart_cmd_parser` (from `uart_rx`)
  * `uart_display` (to `uart_tx`)
  * `matrix_mem`
  * `rand_matrix_gen`
  * `matrix_op`
  * `conv2d` (optional)
  * `countdown_timer`
  * `seg_driver` / `led_driver`

Each arrow should have a short label, for example:

* From `ctrl_fsm` to `matrix_op`: `op_type`, `start`, `operand_addrA`, `operand_addrB`.
* From `matrix_op` back: `op_done`, `result_addr`.

You can draw this in PowerPoint, draw.io, etc., then paste the image into the doc.

### Step 3: Fill the module table

Use a table like the given RPS example, but for your modules: 

| Module name       | Input ports                                                 | Output ports                                                          | Function                                                                                    |
| ----------------- | ----------------------------------------------------------- | --------------------------------------------------------------------- | ------------------------------------------------------------------------------------------- |
| `matrix_calc_top` | `SW`, `BTN`, `UART_RX`                                      | `LED`, `SEG_AN`, `SEG_SEG`, `UART_TX`                                 | Top-level module, connect board I/O and control all submodules.                             |
| `ctrl_fsm`        | mode, flags from `uart_cmd_parser`, `timer_done`, `op_done` | control signals to `matrix_mem`, `matrix_op`, `rand_matrix_gen`, etc. | Main controller FSM: menu, input flow, operand selection, countdown, start/stop operations. |
| `uart_rx`         | `clk`, `rx`                                                 | received byte, data_valid                                             | UART receiver, convert serial input into 8-bit data bytes.                                  |
| `uart_tx`         | `clk`, send_byte, send_valid                                | `tx`, busy                                                            | UART transmitter, send text to PC.                                                          |
| `uart_cmd_parser` | received bytes, data_valid                                  | mode, matrix dims, element value, control flags                       | Parse UART commands and numbers from user input.                                            |
| `uart_display`    | matrix data, status signals                                 | text bytes to `uart_tx`                                               | Format matrices and messages into ASCII text.                                               |
| `matrix_mem`      | write_addr, write_data, write_en, read_addr                 | read_data                                                             | Store matrices, support indexed access and overwrite policy.                                |
| `rand_matrix_gen` | start, matrix size, rng_output                              | write requests to `matrix_mem`, done                                  | Generate random matrices according to given size and count.                                 |
| `matrix_op`       | op_type, operand addresses, control from `ctrl_fsm`         | result matrix write requests, op_done                                 | Perform transpose/add/scalar multiply/matrix multiply.                                      |
| `conv2d` (opt.)   | kernel values, start                                        | result matrix write, done, cycle_count                                | Perform 2D convolution on ROM image with 3×3 kernel.                                        |
| `countdown_timer` | clk, start, config_value                                    | current_count, timeout_flag                                           | Generate countdown seconds and timeout signal.                                              |
| `seg_driver`      | op_type, current_count                                      | `SEG_AN`, `SEG_SEG`                                                   | Drive 7-seg to show operation type and countdown.                                           |
| `led_driver`      | error_flag                                                  | `LED`                                                                 | Drive LEDs to indicate error status.                                                        |

You can simplify or merge modules to match your actual code, but keep the same style.

---

## Part 3 – FSM of the project

The doc wants you to: 

* List the states.
* Draw the state transition diagram.

This is about your **main controller FSM** (`ctrl_fsm`).

### Step 1: Define your states

You don’t need to show *every* tiny hardware state, only the **logical steps** users see.

A reasonable state set for your matrix calculator:

1. `S_RESET` – after reset / power-on, initialize.
2. `S_MAIN_MENU` – show the main menu, wait for mode selection (from switches).
3. `S_MODE_DECODE` – read SW, confirm with button, decide which function to go to.

Then for each function:

* **Matrix input & store**
  4. `S_INPUT_WAIT_DIM` – wait user to input `m`, `n` via UART.
  5. `S_INPUT_WAIT_DATA` – receive `m×n` elements, do range checks.
  6. `S_INPUT_SAVE` – write matrix into `matrix_mem` with correct index.
  7. `S_INPUT_DONE` – print confirmation, then go back to `S_MAIN_MENU`.

* **Random generation**
  8. `S_GEN_WAIT_SPEC` – wait for `m`, `n`, `count`.
  9. `S_GEN_RUN` – control `rand_matrix_gen` to write matrices.
  10. `S_GEN_DONE` – print summary, then back to `S_MAIN_MENU`.

* **Display matrices**
  11. `S_DISP_WAIT_QUERY` – user chooses which size / matrix to show (or “list all”).
  12. `S_DISP_OUTPUT` – read from `matrix_mem` and send by UART.
  13. `S_DISP_DONE` – go back to `S_MAIN_MENU`.

* **Select operation & operands**
  14. `S_OP_SELECT_TYPE` – read operation type from SW (T/A/B/C/J).
  15. `S_OP_SHOW_STOCK` – show matrix inventory (m*n*x list).
  16. `S_OP_OPERAND_SELECT` – user selects operand(s), or system picks randomly.
  17. `S_OP_CHECK` – check dimension constraints; if OK → next; if not → error & countdown.

* **Countdown & error handling**
  18. `S_ERROR` – turn on error LED, start countdown timer.
  19. `S_COUNTDOWN` – show countdown on 7-seg; wait until operands re-entered or timeout.
  20. `S_TIMEOUT` – timeout, discard current input, go back to `S_MAIN_MENU` (or `S_OP_SELECT_TYPE`).

* **Execute operations**
  21. `S_EXECUTE_OP` – start `matrix_op` (or `conv2d`), wait for `done`.
  22. `S_SHOW_RESULT` – print result matrix (and cycle count for convolution).
  23. `S_BACK_TO_MENU` – final state to return to `S_MAIN_MENU`.

You can merge some states if you want the diagram simpler (e.g. combine `S_INPUT_SAVE` + `S_INPUT_DONE` into one “finish input” state).

### Step 2: Draw the state diagram

Use circles / boxes for each state, arrows with conditions:

* `S_RESET → S_MAIN_MENU` on reset done.
* `S_MAIN_MENU → S_MODE_DECODE` when BTN0 pressed.
* `S_MODE_DECODE → S_INPUT_WAIT_DIM` if mode = “matrix input”.
* `S_MODE_DECODE → S_GEN_WAIT_SPEC` if mode = “random generation”.
* `S_MODE_DECODE → S_DISP_WAIT_QUERY` if mode = “display”.
* `S_MODE_DECODE → S_OP_SELECT_TYPE` if mode = “operation”.

Example for operation flow:

* `S_OP_SELECT_TYPE → S_OP_SHOW_STOCK` when BTN0 pressed.
* `S_OP_SHOW_STOCK → S_OP_OPERAND_SELECT` after matrix list printed.
* `S_OP_OPERAND_SELECT → S_OP_CHECK` when user confirms operands.
* `S_OP_CHECK → S_EXECUTE_OP` if operands legal.
* `S_OP_CHECK → S_ERROR` if operands illegal.
* `S_ERROR → S_COUNTDOWN` (start timer).
* `S_COUNTDOWN → S_OP_OPERAND_SELECT` if before timeout user re-enters full operands.
* `S_COUNTDOWN → S_TIMEOUT` if timeout.
* `S_TIMEOUT → S_MAIN_MENU`.

For each arrow, label the **condition**, for example:

* “BTN0 = 1”
* “mode = 2'b01”
* “operands legal”
* “timeout = 1”

Put this whole diagram as one big figure for Part 3.

---

## How you can proceed practically

1. **Write Part 1**

   * Decide exactly which switches/buttons/LEDs/7-seg digits/UART lines you use.
   * Mark them on the board image.
   * Write 1–2 sentences per device like the RPS example.

2. **Write Part 2**

   * Fix your module list (you can copy my suggested table and modify names/ports).
   * Draw a block diagram in PPT / draw.io with top + submodules.
   * Fill the module table.

3. **Write Part 3**

   * Decide on a clean list of ~10–15 states for your controller.
   * Draw the state diagram with arrows and conditions.
   * Under the diagram, write a short explanation (1–2 lines per state).

If you’d like, you can tell me **which modules you have really written in Verilog so far**, and I can help you generate a **ready-to-paste module table + FSM description** directly in the format of this document.

---

---

**中文回答**

你现在要完成的这份 *Architecture Design Document*，其实就是三件事：
1）说明你用了哪些输入/输出器件；
2）说明你的电路是怎样分模块搭出来的；
3）画出你的主控 FSM（包含状态列表和状态转移图）。

下面我用“矩阵计算器”的实际需求，给你一个可以直接照着写的步骤。

---

## 总体思路

1. **Part 1 – 输入/输出设备说明**

   * 放一张开发板图片，把开关、按键、LED、数码管、UART 接口标出来。
   * 用短句说明每个 I/O 在你的系统里的作用。

2. **Part 2 – 工程结构说明**

   * 画一张 **模块结构图**（顶层 + 子模块 + 连接关系）。
   * 做一个 **模块说明表**：模块名、输入端口、输出端口、功能。
   * 这一部分就是你的“系统结构设计”。

3. **Part 3 – 状态机（FSM）**

   * 列出主控制器的所有状态。
   * 画一张 **状态转移图**，说明在什么条件下从哪个状态跳到哪个状态。

按这个顺序写，就能完整填满这份 design 文档。

---

## Part 1 – 输入/输出设备

文档要求你： 

* 在开发板图片上标出输入输出器件的位置；
* 对系统中使用到的每个 I/O 做文字说明。

### 第一步：确定你真正用到的 I/O 列表

根据矩阵计算器的项目要求，你大概会有：

* **输入设备**

  * **拨码开关（SW）**

    * 用来选择模式/运算类型。
    * 示例：

      * `SW[2:0]`：选择系统模式

        * 000：矩阵输入
        * 001：随机生成矩阵
        * 010：矩阵显示
        * 011：矩阵运算
        * 100：参数配置
  * **按键（BTN）**

    * 用来“确认/开始/复位”。
    * 示例：

      * `BTN0`：确认当前选择或开始运算
      * `BTN1`：复位
  * **UART 接收（UART_RX）**

    * 从 PC 端输入：矩阵行列数、矩阵元素、生成数量、参数设置等。

* **输出设备**

  * **LED 灯**

    * 至少一个做“错误指示灯”。

      * `LED0`：1 表示输入/操作非法，0 表示正常。
    * 也可以加一些 LED 调试或提示“已完成”。
  * **数码管（7-seg）**

    * 显示 **运算类型**（T/A/B/C/J）和 **倒计时数字**。
    * 示例：

      * 某几位 digits + 段选，用一个位置显示剩余秒数，另一个位置显示运算类型。
  * **UART 发送（UART_TX）**

    * 向 PC 输出：

      * 目前存的矩阵列表
      * 选中的操作数
      * 运算结果
      * 卷积结果及时钟周期数（如果你做卷积）

### 第二步：在文档中写出来

1. 插入一张 **开发板的图片**（可以用实验讲义或官方手册里的）。
2. 用箭头/文本框，给图上的：

   * SW 区域
   * BTN 区域
   * LED 区域
   * 数码管区域
   * UART 接口
     标上编号或简短文字。
3. 仿照示例写一段说明，例如：

> **输入设备**
>
> * `SW[2:0]`：用于选择系统工作模式（矩阵输入/随机生成/显示/运算/参数配置）。
> * `BTN0`：确认当前选择或开始执行当前操作。
> * `BTN1`：系统复位键。
> * `UART_RX`：接收来自 PC 的矩阵维度、矩阵元素和系统配置参数。

> **输出设备**
>
> * `LED0`：错误指示灯（点亮表示当前输入或操作非法）。
> * `7-segment`：显示当前运算类型和倒计时计数值。
> * `UART_TX`：在串口终端中显示矩阵列表、操作数及运算结果。

这样的写法和文档里“石头剪刀布”的例子风格是一致的，只是内容换成你的矩阵计算器。

---

## Part 2 – 工程结构描述

文档要求你： 

* 画出 **电路结构图**：

  * 顶层和子模块的关系、输入输出端口、模块之间连接；
  * **不能**直接用 Vivado 自动生成的图。
* 再用一个表说明每个模块的功能和端口。

### 第一步：确定你的模块划分

对矩阵计算器，一个很清晰的设计是：

1. **顶层模块** `matrix_calc_top`

   * 连接开发板 I/O（SW, BTN, LED, 数码管, UART）。
   * 例化所有子模块，负责整体连线。

2. **串口相关模块**

   * `uart_rx` – 串口接收，转为 8 位数据。
   * `uart_tx` – 串口发送，把字节发给 PC。

3. **命令解析 + 文本格式化**

   * `uart_cmd_parser` – 把 UART 输入解析成模式、矩阵规格、元素值、配置命令等。
   * `uart_display` – 把内部数据（矩阵、状态等）转成 ASCII 文本给 `uart_tx`。

4. **矩阵存储管理**

   * `matrix_mem` – RAM/寄存器阵列，按（m, n, index）存矩阵；负责超出数量时覆盖旧矩阵。

5. **随机数 & 随机矩阵生成**

   * `rng` – 基于 LFSR 的伪随机数发生器。
   * `rand_matrix_gen` – 调用 `rng` 填充矩阵元素，再写入 `matrix_mem`。

6. **矩阵运算单元（ALU）**

   * `matrix_op` – 里面实现：

     * 转置
     * 加法
     * 数乘
     * 矩阵乘法
   * 你也可以细分成 `transpose_unit`、`add_unit` 等。

7. **卷积模块**（如果你打算实现）

   * `conv2d` – 读 ROM 图像、接收 3×3 卷积核，输出 8×10 的结果 + 计数时钟周期数。

8. **主控制状态机**

   * `ctrl_fsm` – 负责菜单切换、输入流程、操作数选择、倒计时管理、触发运算等。

9. **定时/倒计时模块**

   * `countdown_timer` – 提供 1Hz tick 和倒计时数值，以及“超时”标志。

10. **显示驱动**

    * `seg_driver` – 把运算类型与倒计时数转换成数码管段码。
    * `led_driver` – 用 error_flag 驱动 LED。

你可以根据自己实际的代码简化或合并，只要逻辑清楚就好。

### 第二步：画电路结构图

在一页上，画一个大框：**`matrix_calc_top`**

* 左边连外部输入：

  * `SW`、`BTN`、`UART_RX`
* 右边连外部输出：

  * `LED`、`7SEG`、`UART_TX`

在大框内部画出：

* 中间放 `ctrl_fsm`（主控制器）。
* 周围放：

  * `uart_rx` + `uart_cmd_parser`
  * `uart_tx` + `uart_display`
  * `matrix_mem`
  * `rand_matrix_gen`
  * `matrix_op`
  * `conv2d`（可选）
  * `countdown_timer`
  * `seg_driver` / `led_driver`

用箭头相连，并尽量在箭头旁写简单的信号含义，例如：

* `ctrl_fsm → matrix_op`：`op_type, start, addrA, addrB`
* `matrix_op → ctrl_fsm`：`op_done`
* `countdown_timer → ctrl_fsm`：`timeout_flag`

这样一张图，就是你 Part 2 要求的结构图。

### 第三步：写模块说明表

按示例的表格形式写，比如：

| 模块名               | 输入端口                                              | 输出端口                                               | 功能说明                                |
| ----------------- | ------------------------------------------------- | -------------------------------------------------- | ----------------------------------- |
| `matrix_calc_top` | `SW`, `BTN`, `UART_RX`                            | `LED`, `SEG_AN`, `SEG_SEG`, `UART_TX`              | 顶层模块，连接开发板 I/O，例化并连接所有子模块。          |
| `ctrl_fsm`        | 模式选择、`uart_cmd_parser` 的标志、`timer_done`、`op_done` | 控制信号到 `matrix_mem`、`matrix_op`、`rand_matrix_gen` 等 | 主控制状态机：负责菜单、输入流程、操作数选择、倒计时与开始/停止运算。 |
| `uart_rx`         | `clk`, `rx`                                       | 接收字节、数据有效标志                                        | 串口接收模块，将串行数据转为 8 位并给解析模块。           |
| `uart_tx`         | `clk`, 待发送字节、发送使能                                 | `tx`, busy                                         | 串口发送模块，将 ASCII 字符发送给 PC。            |
| `uart_cmd_parser` | 接收字节和有效标志                                         | 模式、矩阵行列数、元素值、配置指令等信号                               | 解析串口输入命令与数字。                        |
| `uart_display`    | 矩阵数据、状态信息                                         | 字符流输出给 `uart_tx`                                   | 将矩阵和提示信息格式化为可读文本。                   |
| `matrix_mem`      | 写地址、写数据、写使能、读地址                                   | 读数据                                                | 存储所有矩阵，支持按编号读写并实现覆盖策略。              |
| `rand_matrix_gen` | 开始信号、矩阵规格、`rng` 输出                                | 写入 `matrix_mem` 的请求及 done 标志                       | 根据给定规格生成随机矩阵并存入存储。                  |
| `matrix_op`       | 运算类型、操作数地址、来自 `ctrl_fsm` 的控制                      | 写结果矩阵的数据/地址、`op_done`                              | 完成转置、加法、数乘和矩阵乘法。                    |
| `conv2d`（选做）      | 3×3 卷积核、开始信号                                      | 输出矩阵写入请求、完成标志、`cycle_count`                        | 对 ROM 图像执行 2D 卷积，并统计时钟周期。           |
| `countdown_timer` | 时钟、开始信号、配置好的倒计时初值                                 | 当前计数值、超时标志                                         | 产生秒级倒计时和超时信号。                       |
| `seg_driver`      | 运算类型编码、当前倒计时                                      | `SEG_AN`, `SEG_SEG`                                | 驱动数码管显示运算类型和剩余时间。                   |
| `led_driver`      | 错误标志                                              | `LED`                                              | 驱动 LED 显示系统错误状态。                    |

根据你实际的模块名和端口，把表格稍微改一下，就可以直接贴进文档。

---

## Part 3 – 工程 FSM

文档要你： 

* 列出项目中的状态；
* 画状态转移图。

这里说的就是你的 **主控 FSM**（比如 `ctrl_fsm`）。

### 第一步：设计状态列表

不需要把所有时钟级别的小状态都列出来，只要 **用户可感知的步骤**。一个比较完整又不太复杂的状态集合：

1. `S_RESET` – 上电或复位后，系统初始化。
2. `S_MAIN_MENU` – 显示主菜单，等待模式选择（从 SW 读）。
3. `S_MODE_DECODE` – 按键确认后，根据 SW 决定跳到哪种功能。

**矩阵输入功能：**

4. `S_INPUT_WAIT_DIM` – 等待 UART 输入矩阵行数 m、列数 n。
5. `S_INPUT_WAIT_DATA` – 接收 m×n 个元素，做范围检查和数量处理。
6. `S_INPUT_SAVE` – 把矩阵写入 `matrix_mem`。
7. `S_INPUT_DONE` – 串口输出成功提示，返回 `S_MAIN_MENU`。

**随机生成：**

8. `S_GEN_WAIT_SPEC` – 等待用户输入 m、n 和生成数量。
9. `S_GEN_RUN` – 控制 `rand_matrix_gen` 生成并存储矩阵。
10. `S_GEN_DONE` – 输出生成结果信息，回到 `S_MAIN_MENU`。

**矩阵显示：**

11. `S_DISP_WAIT_QUERY` – 用户通过 UART 选择要显示哪个规格/编号的矩阵。
12. `S_DISP_OUTPUT` – 逐行从 `matrix_mem` 读出并通过 UART 输出。
13. `S_DISP_DONE` – 回到 `S_MAIN_MENU`。

**矩阵运算相关：**

14. `S_OP_SELECT_TYPE` – 从 SW 读取运算类型（T/A/B/C/J），按键确认。
15. `S_OP_SHOW_STOCK` – 串口输出当前矩阵库存信息（m*n*x 列表）。
16. `S_OP_OPERAND_SELECT` – 用户输入操作数编号，或系统随机选择操作数。
17. `S_OP_CHECK` – 检查操作数维度是否符合运算要求（加法同型、乘法内维相等等）。

**错误与倒计时：**

18. `S_ERROR` – 点亮错误 LED，启动倒计时模块。
19. `S_COUNTDOWN` – 数码管显示倒计时，等待用户重新输入操作数。
20. `S_TIMEOUT` – 倒计时结束仍未成功输入 → 丢弃本次输入，回到菜单或重新选择运算。

**执行运算：**

21. `S_EXECUTE_OP` – 根据类型启动 `matrix_op` 或 `conv2d`，等待完成。
22. `S_SHOW_RESULT` – 将结果矩阵（以及卷积的时钟周期数）通过 UART 输出。
23. `S_BACK_TO_MENU` – 收尾状态，返回 `S_MAIN_MENU`。

你可以根据代码情况合并某些状态，比如把 `S_INPUT_SAVE` 和 `S_INPUT_DONE` 合并成一个“输入完成”状态。

### 第二步：画状态转移图

画一张图，每个状态一个圈/矩形，用箭头连接，箭头上标条件：

* `S_RESET → S_MAIN_MENU`：系统上电或复位完成。
* `S_MAIN_MENU → S_MODE_DECODE`：按下确认键 `BTN0`。
* `S_MODE_DECODE → S_INPUT_WAIT_DIM`：模式选择为“矩阵输入”。
* `S_MODE_DECODE → S_GEN_WAIT_SPEC`：模式为“随机生成”。
* `S_MODE_DECODE → S_DISP_WAIT_QUERY`：模式为“矩阵显示”。
* `S_MODE_DECODE → S_OP_SELECT_TYPE`：模式为“矩阵运算”。

例如运算流程的部分：

* `S_OP_SELECT_TYPE → S_OP_SHOW_STOCK`：按键确认运算类型。
* `S_OP_SHOW_STOCK → S_OP_OPERAND_SELECT`：库存列表输出完毕。
* `S_OP_OPERAND_SELECT → S_OP_CHECK`：用户（或系统）选定操作数并确认。
* `S_OP_CHECK → S_EXECUTE_OP`：操作数合法。
* `S_OP_CHECK → S_ERROR`：操作数非法。
* `S_ERROR → S_COUNTDOWN`：启动倒计时。
* `S_COUNTDOWN → S_OP_OPERAND_SELECT`：倒计时没结束前，用户重新正确输入操作数。
* `S_COUNTDOWN → S_TIMEOUT`：倒计时结束仍未成功输入。
* `S_TIMEOUT → S_MAIN_MENU`：回到主菜单。

画完图之后，在图下写几行文字简单解释每个状态的作用即可。

---

## 实际动手建议

你可以按这个顺序来写文档：

1. **先写 Part 1**

   * 决定你确实要用哪些 SW/BTN/LED/数码管/UART。
   * 画/标开发板图。
   * 写“输入设备”“输出设备”的描述段落。

2. **再写 Part 2**

   * 确认你的 Verilog 工程中有哪些模块。
   * 画模块结构图（顶层 + 子模块）。
   * 用表格写清每个模块的端口和功能。

3. **最后写 Part 3**

   * 用上面给的状态列表，稍微删减成你觉得合适的一套。
   * 画状态转移图。
   * 用文字对状态和转移条件做简短说明。

如果你愿意，可以把你目前的 **模块名字 + 顶层端口列表** 发给我，我可以帮你直接生成一份 **可直接粘贴到设计文档里的 Part 2 模块表格和 Part 3 状态说明**。这样你只需要再去画两张图就基本完成整份 design 文档了。
