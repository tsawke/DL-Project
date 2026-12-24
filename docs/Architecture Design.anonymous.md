# Architecture Design - DL Project

## Group Members

| Name(zh) | Name(en) | Student ID |
| :------: | :------: | :--------: |
|  ***  |  ***  |  ***  |
|  ***  |  ***   |  ***  |
|  ***  |  ***  |  ***  |

## Task Allocation

|                     Section                      |                            Owner                             |
| :----------------------------------------------: | :----------------------------------------------------------: |
|           Overall System Block Diagram           |                            ***                            |
|          Top-level `top_matrix_calc.v`           |                            ***                            |
|        Main control FSM `control_unit.v`         |  *** (FSM implementation) + *** (flow / state design)   |
|          UART wrapper `uart_wrapper.v`           |                            ***                            |
|                   On-board IO                    |                            ***                            |
|        Matrix storage `matrix_storage.v`         |                            ***                            |
|          Arithmetic core `matrix_alu.v`          | *** (logic implementation) + *** (algorithms & interfaces) |
|          Convolution core `conv_core.v`          |                            ***                            |
|        ASCII parsing `ascii_rx_parser.v`         |                            ***                             |
|      Output formatter `output_formatter.v`       |                            ***                             |
|            PC-side UI & test scripts             |                            ***                             |
| Golden reference algorithms & verification plan  |                            ***                             |
| Development plan, workload split & risk analysis |                             All                              |

## Part1. The Input/Output device used in the project

In this project we mainly use on-board switches, buttons, LEDs, seven-segment displays, and UART (serial port) to talk to the FPGA.

![image-20251202041327375](./assets/image-20251202041327375.png)

### 1.1 Input device

**(1) DIP Switches SW[7:0]**

The on-board slide switches are used to select the working mode and configuration options of the matrix system.

- `SW[2:0]` – main system mode  
  - `000`: Matrix input and store  
  - `001`: Random matrix generation and store  
  - `010`: Matrix display  
  - `011`: Matrix operations (transpose / add / scalar / multiply / convolution)  
  - `100`: Parameter configuration (maximum matrix count, value range, etc.)

- `SW[7:3]` – extension / debug bits  
  These higher bits can be reserved for additional features, such as:
  - enabling verbose debug printing,
  - enabling timing measurement,
  - or switching to a special “demo” mode.

---

**(2) Push Buttons BTN[3:0]**

The on-board push buttons are used as “OK” and “RESET” keys.

- `BTN0` – **Confirm / Start**  
  - In the main menu, it confirms the mode selected by the switches.  
  - In sub-procedures, it confirms that user input is finished and the system can proceed.

- `BTN1` – **System reset**  
  - When pressed, the system returns to the reset state and then automatically goes back to the main menu.

- `BTN2`, `BTN3` – **Reserved**  
  - These buttons are reserved for optional functions (for example “next/previous option” or “pause/continue”).

---

**(3) UART RX (serial input)**

The UART RX signal comes from the on-board USB–serial connector.  
A PC serial terminal sends commands and data to the FPGA, including:

- matrix size (`m` rows and `n` columns),
- matrix elements (row by row),
- parameters for random matrix generation (`m n count`),
- configuration such as value range and maximum matrix count,
- the index of matrices to display or to use as operands.

The `uart_rx` module converts serial data into 8-bit bytes for the command parser and the control state machine.

---

### 1.2 Output device

**(1) LED group LED[7:0]**

The LEDs provide a simple visual indication of system status.

- `LED0` – **Error flag**  
  - `1`: illegal input or invalid operand  
  - `0`: no error

- `LED1` – **Operation running** (matrix operation in progress)

- `LED2` – **Configuration mode** indicator

- `LED3` – **UART RX activity** (recent receive event)

- `LED4` – **UART TX activity** (recent transmit event)

- `LED5`–`LED7` – reserved for internal debug or state display.

---

**(2) Seven-segment display**

The on-board eight-digit seven-segment display shows the current operation and some key information.

Typical usage:

- The leftmost digit displays the operation code:  
  - `T` – transpose  
  - `A` – add  
  - `b` – scalar multiply  
  - `C` – matrix multiply  
  - `J` – convolution

- The middle digits display matrix indices or intermediate step numbers.

- The rightmost two digits display a countdown or step counter, for example during error handling or long computations.

The `seg_driver` module converts the operation type and numbers into `SEG_AN` and `SEG_SEG` signals that control the hardware display.

---

**(3) UART TX (serial output)**

UART TX sends human-readable information back to the PC through the same USB–serial connector, including:

- the list of matrices and their sizes (for example `M0: 4x4`, `M1: 3x5`),
- the selected operands and operation type,
- matrix contents (numbers separated by spaces, rows separated by newlines),
- operation results,
- convolution results and total cycle count (if implemented),
- prompts, error messages, and configuration information.

The `uart_display` module formats internal data into ASCII characters, and the `uart_tx` module sends them out through the serial line.

## Part2. Describe the structure of the project 

The design is split into a clear top module and several simple submodules. 

The top module connects to the board pins (switches, buttons, LEDs, seven-segment display, UART). 

Each submodule does one small job, which makes the code easier to understand, verify and debug.

---

### 2.1 Overall Architecture

Main idea:

- `matrix_calc_top`
  - Top-level wrapper
  - Connects SW / BTN / LED / seven-seg / UART pins
  - Instantiates all other modules and wires their interfaces

- `ctrl_fsm`
  - Main controller state machine
  - Handles menu, input flow, random generation, display, operations, error handling and countdown

- UART side
  - `uart_rx` – receives serial bits and converts them into 8-bit bytes  
  - `uart_cmd_parser` – turns the byte stream into “commands + numbers”  
  - `uart_display` – formats internal data into readable text  
  - `uart_tx` – sends the formatted bytes back to the PC

- Matrix side
  - `matrix_mem` – stores multiple matrices and their sizes
  - `rng` – pseudo random number generator
  - `rand_matrix_gen` – uses `rng` to create random matrices and write them into `matrix_mem`

- Operation side
  - `matrix_op` – transpose, add, scalar multiply, matrix multiply
  - `conv2d` (optional) – 2D convolution engine with optional built-in image / kernel ROM

- Time & display side
  - `countdown_timer` – generates a seconds countdown and timeout flag
  - `seg_driver` – drives the seven-segment display to show operation type, indices and countdown
  - `led_driver` – drives the LEDs to show error flag and basic status bits

A simple block diagram is drawn in the report (hand-drawn style, **not** the Vivado auto diagram).

---

### 2.2 Module List

The table below summarises the main modules, their inputs/outputs, and their functions.

| Module name         | Inputs                                                       | Outputs                                                      | Function                                                     |
| ------------------- | ------------------------------------------------------------ | ------------------------------------------------------------ | ------------------------------------------------------------ |
| `matrix_calc_top`   | Board pins: `SW`, `BTN`, `UART_RX`, `clk`, `rst_n`           | Board pins: `LED`, `SEG_AN`, `SEG_SEG`, `UART_TX`            | Top-level wrapper. Connects FPGA pins and instantiates all submodules. |
| `ctrl_fsm`          | Mode from `SW`, button events, parser flags, `timeout`, `op_done`, reset | Control to `matrix_mem`, `rand_matrix_gen`, `matrix_op`, `conv2d`, `uart_display`, `countdown_timer` | Main controller. Decides which state the system is in and what each module should do. |
| `uart_rx`           | `clk`, `rst_n`, `rx`                                         | `rx_data[7:0]`, `rx_valid`                                   | UART receiver. Samples serial line and outputs bytes from the PC. |
| `uart_tx`           | `clk`, `rst_n`, `tx_data[7:0]`, `tx_valid`                   | `tx`, `tx_busy`                                              | UART transmitter. Sends bytes to the PC terminal.            |
| `uart_cmd_parser`   | `rx_data[7:0]`, `rx_valid`                                   | Command codes, matrix sizes, element values, configuration signals | Parses UART input into clean control signals and numeric parameters. |
| `uart_display`      | Matrix data, operation results, configuration info, status flags | ASCII bytes and `tx_valid` to `uart_tx`                      | Formats matrices, results and messages as human-readable text for UART. |
| `matrix_mem`        | Write address/data/enable, read address, global control signals | Read data                                                    | Central matrix storage (BRAM or RAM). Holds all matrices with read/write support. |
| `rng`               | `clk`, `rst_n`, enable                                       | Random value                                                 | Simple LFSR-based pseudo random number generator.            |
| `rand_matrix_gen`   | Start pulse, matrix size, matrix count, random value from `rng` | Write requests to `matrix_mem`, `gen_done`                   | Uses `rng` to generate random matrices and store them into memory. |
| `matrix_op`         | Operation type, operand addresses, data from `matrix_mem`, control from `ctrl_fsm` | Result write requests to `matrix_mem`, `op_done`             | Performs transpose / add / scalar multiply / matrix multiply on selected matrices. |
| `conv2d` (optional) | Kernel parameters, start signal, data from memory / image ROM, `clk` | Result data writes, `conv_done`, `cycle_count`               | Optional 2D convolution engine on matrices or built-in image ROM (bonus feature). |
| `countdown_timer`   | `clk`, `rst_n`, start, initial count value                   | Current count, `timeout`                                     | Provides second-based countdown and timeout flag for error handling or menu timeout. |
| `seg_driver`        | Operation type code, matrix indices, countdown value         | `SEG_AN[7:0]`, `SEG_SEG[7:0]`                                | Drives the seven-seg display to show current operation and countdown. |
| `led_driver`        | Error flag, running flag, config flag, UART activity, debug bits | `LED[7:0]`                                                   | Drives LEDs to indicate error, running status, config mode and optional debug information. |

![image-20251202051130585](./assets/image-20251202051130585.png)

## Part3. FSM of the project 

The main controller (`ctrl_fsm`) is written as a simple finite state machine.  

It controls the menu, input, random generation, display, operations, configuration, errors and timeout.

The states are deliberately kept simple and readable.

---

### 3.1 State List

Below is the state set used in the report.

1. `S_RESET` – Reset / init  
   - After power-up or `BTN1`.  
   - Clear registers and set default configuration.  
   - Then go to `S_MAIN_MENU`.

2. `S_MAIN_MENU` – Main menu  
   - Wait for user to choose mode by `SW[2:0]`.  
   - When `BTN0` is pressed, go to `S_MODE_DECODE`.

3. `S_MODE_DECODE` – Decode mode  
   - Read `SW[2:0]`.  
   - If mode = input, go to `S_INPUT_WAIT_DIM`.  
   - If mode = random, go to `S_GEN_WAIT_SPEC`.  
   - If mode = display, go to `S_DISP_WAIT_QUERY`.  
   - If mode = operation, go to `S_OP_SELECT_TYPE`.  
   - If mode = configuration, go to `S_CFG_WAIT_PARAM`.

---

#### Matrix input

4. `S_INPUT_WAIT_DIM` – Wait for dimensions  
   - Get `m` and `n` from UART.  
   - Check if they are in the valid range.  
   - If valid → `S_INPUT_WAIT_DATA`;  
   - if not valid → `S_ERROR`.

5. `S_INPUT_WAIT_DATA` – Wait for elements  
   - Receive `m*n` elements from UART.  
   - Check value range and element count.  
   - If the number of elements is not correct, go to `S_ERROR`.  
   - Otherwise go to `S_INPUT_SAVE`.

6. `S_INPUT_SAVE` – Save matrix  
   - Write matrix into `matrix_mem` with an index.  
   - Handle overwrite when the memory is full.  
   - Then go to `S_INPUT_DONE`.

7. `S_INPUT_DONE` – Input done  
   - Print “input OK” message through UART.  
   - Go back to `S_MAIN_MENU`.

---

#### Random generation

8. `S_GEN_WAIT_SPEC` – Wait for random spec  
   - Get `m`, `n`, and matrix count from UART.  
   - If all parameters are valid → `S_GEN_RUN`;  
   - otherwise → `S_ERROR`.

9. `S_GEN_RUN` – Generate random matrices  
   - Use `rng` + `rand_matrix_gen` to create matrices.  
   - Store them in `matrix_mem` according to the current configuration.  
   - When done → `S_GEN_DONE`.

10. `S_GEN_DONE` – Generation done  
    - Print summary message by UART.  
    - Go back to `S_MAIN_MENU`.

---

#### Matrix display

11. `S_DISP_WAIT_QUERY` – Wait display request  
    - User chooses which matrix (or which size / index) to display via UART or switches.  
    - Then go to `S_DISP_OUTPUT`.

12. `S_DISP_OUTPUT` – Output matrix  
    - Read matrix data from `matrix_mem`.  
    - Send it line by line through UART.  
    - When finished → `S_DISP_DONE`.

13. `S_DISP_DONE` – Display done  
    - Return to `S_MAIN_MENU`.

---

#### Matrix operations

14. `S_OP_SELECT_TYPE` – Choose operation type  
    - Read operation type from switches.  
    - Show the type code on the seven-segment display.  
    - When `BTN0` is pressed → `S_OP_SHOW_STOCK`.

15. `S_OP_SHOW_STOCK` – Show matrix list  
    - Print current matrix inventory (`m*n*x`) via UART.  
    - Then go to `S_OP_OPERAND_SELECT`.

16. `S_OP_OPERAND_SELECT` – Choose operands  
    - User selects matrix indices via UART (or the system picks random ones).  
    - For scalar operations, also choose the scalar value.  
    - After confirmation → `S_OP_CHECK`.

17. `S_OP_CHECK` – Check operands  
    - Check size rules for the chosen operation (add, multiply, etc.).  
    - If operands are legal → `S_EXECUTE_OP`.  
    - If operands are not legal → `S_ERROR`.

---

#### Error and countdown

18. `S_ERROR` – Error state  
    - Turn on the error LED and optionally print an error message.  
    - Load the countdown timer with an initial value.  
    - Go to `S_COUNTDOWN`.

19. `S_COUNTDOWN` – Countdown  
    - Seven-seg shows the remaining seconds from `countdown_timer`.  
    - If the user corrects the operands or parameters and confirms before `timeout = 1` → `S_EXECUTE_OP`.  
    - If the new operands are still illegal, the FSM may go back to `S_ERROR` and repeat the process.  
    - If `timeout = 1` (signal from `countdown_timer`) → `S_TIMEOUT`.

20. `S_TIMEOUT` – Timeout  
    - Cancel the current operation attempt.  
    - Optionally print a timeout message.  
    - Return to `S_MAIN_MENU`.

---

#### Execute operations

21. `S_EXECUTE_OP` – Do the operation  
    - Start `matrix_op` or `conv2d` according to the selected type.  
    - Wait for `op_done` / `conv_done`.  
    - Then go to `S_SHOW_RESULT`.

22. `S_SHOW_RESULT` – Show result  
    - Output result matrix via UART.  
    - For convolution, also output the total cycle count.  
    - Then go to `S_BACK_TO_MENU`.

23. `S_BACK_TO_MENU` – Back to menu  
    - Clear temporary flags and intermediate registers if needed.  
    - Return to `S_MAIN_MENU`.

---

#### Configuration mode

24. `S_CFG_WAIT_PARAM` – Wait for configuration parameters  
    - Receive value range, maximum matrix count, and other options from UART.  
    - If parameters are valid → `S_CFG_APPLY`;  
    - otherwise → `S_ERROR`.

25. `S_CFG_APPLY` – Apply configuration  
    - Update internal configuration registers used by input checks and random generator.  
    - Optionally print the new configuration by UART.  
    - Then go to `S_CFG_DONE`.

26. `S_CFG_DONE` – Configuration done  
    - Return to `S_MAIN_MENU`.

---

### 3.2 Transition Summary

Main transitions (text description):

- `S_RESET → S_MAIN_MENU` after initialisation.  
- `S_MAIN_MENU → S_MODE_DECODE` when `BTN0 = 1`.  
- `S_MODE_DECODE → S_INPUT_WAIT_DIM` / `S_GEN_WAIT_SPEC` / `S_DISP_WAIT_QUERY` / `S_OP_SELECT_TYPE` / `S_CFG_WAIT_PARAM` depending on `SW[2:0]`.  

- **Input branch**:  
  `S_INPUT_WAIT_DIM → S_INPUT_WAIT_DATA → S_INPUT_SAVE → S_INPUT_DONE → S_MAIN_MENU`  
  (with possible jumps to `S_ERROR` on invalid input).

- **Random branch**:  
  `S_GEN_WAIT_SPEC → S_GEN_RUN → S_GEN_DONE → S_MAIN_MENU`  
  (invalid parameters go to `S_ERROR`).

- **Display branch**:  
  `S_DISP_WAIT_QUERY → S_DISP_OUTPUT → S_DISP_DONE → S_MAIN_MENU`.

- **Operation branch**:  
  `S_OP_SELECT_TYPE → S_OP_SHOW_STOCK → S_OP_OPERAND_SELECT → S_OP_CHECK`.  
  - If operands are legal:  
    `S_OP_CHECK → S_EXECUTE_OP → S_SHOW_RESULT → S_BACK_TO_MENU → S_MAIN_MENU`.  
  - If operands are illegal:  
    `S_OP_CHECK → S_ERROR → S_COUNTDOWN`.  
    In `S_COUNTDOWN`, if the user fixes operands before `timeout = 1`, go to `S_EXECUTE_OP`;  
    otherwise `S_COUNTDOWN → S_TIMEOUT → S_MAIN_MENU`.

- **Configuration branch**:  
  `S_CFG_WAIT_PARAM → S_CFG_APPLY → S_CFG_DONE → S_MAIN_MENU`  
  (invalid configuration goes to `S_ERROR`).

A graphical state diagram in the report will draw each state as a node and label arrows with conditions such as “BTN0 pressed”, “mode = input”, “operands OK”, “timeout = 1”, etc.
