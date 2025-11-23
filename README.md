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
