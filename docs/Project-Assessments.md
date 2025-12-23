# Assessments

## 1. Interfaces & Indicators

1. The system shall enter each functional mode by **setting a DIP-switch mode code** and pressing a **confirm button**.
2. The system shall communicate with a PC via **UART** for data input and output display.
3. The system shall provide **LED** warning indication for invalid input/selection.
4. The system shall use a **7-seg display** to show key status such as operation type and countdown.

## 2. Operating Modes

The system shall at minimum provide the following modes (each entered via DIP-switch selection + confirm):

1. Matrix Input Mode
2. Random Matrix Generation Mode
3. Automatic Matrix Storage Mechanism
4. Matrix Display Mode
5. Computation (Operation) Mode

## 3. Matrix Input Mode

1. The system shall accept matrix input in the following order:

   1. dimensions **m, n**
   2. followed by **m×n** elements in row-major order
2. **Dimension validation**: m and n shall be within the supported range (tests indicate **1~5**). If out of range:

   1. the warning LED shall turn on
   2. the input shall be rejected and re-entry shall be required
3. **Element range**: by default, each element shall be within **0~9**. If any element is out of range:

   1. the warning LED shall turn on
   2. the input shall be rejected and re-entry shall be required
4. **Insufficient elements**: if fewer than m×n elements are provided, missing elements shall be **filled with 0**.
5. **Excess elements**: if more than m×n elements are provided, only the first m×n shall be used and the rest shall be ignored.

## 4. Random Matrix Generation Mode

1. The system shall generate random matrices after the user inputs **m, n**, and the number of matrices **k**.
2. The number of matrices generated per request shall be limited (tests indicate **k ≤ 2**, producing matrices A and B).
3. Generated elements shall exhibit **randomness** and shall fall within the currently configured element range.
4. Generated matrices shall be stored automatically and viewable in display mode.

## 5. Storage, IDs, and Overwrite Policy

1. The system shall **automatically store** both user-input and system-generated matrices.
2. Each stored matrix shall be assigned a **unique ID** (non-repeating).
3. Storage shall be organized by matrix size (m×n). For each size, the system shall store up to **x matrices** (default **x=2**).
4. **No overwrite when not full**: if the storage for a given size is not full, a new matrix of the same size shall not overwrite existing ones.
5. **Overwrite when full**: once the limit is reached, inserting another matrix of the same size shall overwrite according to the observed behavior (equivalent to overwriting the oldest entry; FIFO/circular overwrite is acceptable).

## 6. Matrix Display & UART Output Format

1. The system shall output matrices over UART in Matrix Display Mode.
2. Formatting:

   1. Elements in the same row shall be separated by **spaces or tabs**
   2. Rows shall be separated by **newline**, printed top-to-bottom
3. Multiple matrices shall be printed sequentially from top to bottom.
4. The system shall allow the user to specify **m and n**, and then output **all matrices of that size** along with their IDs.
5. The system shall provide **storage statistics** over UART, including:

   1. total matrix count
   2. a list of size-count descriptors equivalent to `m*n*x` (x = count for that size)

## 7. Operation Type Selection & Indication

1. The system shall support Computation Mode and operation type selection.
2. The 7-seg display shall indicate the selected operation type at least as:

   1. **T**: transpose
   2. **A**: addition
   3. **B**: scalar multiplication
   4. **C**: matrix multiplication
   5. **J**: convolution
3. The system shall allow switching operation type or returning to menu during the computation workflow.

## 8. Manual Operand Selection & Operand Categories

1. The system shall support **manual operand selection**, and shall provide UART feedback to confirm the selected operand(s).
2. Operand categories shall include:

   1. **Single-matrix operations** (e.g., transpose; convolution is also shown as a single-matrix example in the tests)
   2. **Two-matrix operations** (e.g., addition, multiplication)
   3. **Matrix + scalar** (scalar entered via DIP-switch or UART)
3. Each selection shall be confirmed via the confirm button.

## 9. Operand Validation, Warning, and Countdown

1. Before computation, the system shall validate operand compatibility (e.g., dimension constraints).
2. If operands are invalid:

   1. the warning LED shall turn on
   2. a countdown timer shall start (default **10s**) and be shown on the 7-seg display
3. Countdown time shall be configurable at runtime in the range **5~15s** without regenerating the bitstream.
4. During countdown:

   1. If the user does not complete re-entry before timeout, the input shall be discarded and the system shall return to the operand-selection start stage.
   2. If new operands are entered, the system shall re-validate:

      1. still invalid → warning + restart countdown
      2. valid → LED off, stop countdown, proceed to computation

## 10. Automatic Operand Selection Mode

1. The system shall support automatically selecting valid operands from stored matrices.
2. Selected operands shall be displayed via UART in order (e.g., A×B: show A then B).
3. If multiple valid operand combinations exist, selection shall be **randomized** (not always the same pair across runs).
4. For scalar multiplication, the scalar shall be randomly chosen within **0~9** and be observable/verifiable.

## 11. Computation Outputs

The system shall implement and output results (via UART, using the same matrix display formatting) for:

1. transpose
2. addition
3. scalar multiplication
4. matrix multiplication
5. convolution (J), with the ability to judge correctness (Y/N)

## 12. Output Alignment

1. For all-positive elements, UART matrix output shall be **left-aligned**.
2. With mixed 1-digit and multi-digit values, output shall maintain readable column alignment using the same left-alignment rule.

## 13. Configurable Parameters

1. The per-size maximum storage count **x** shall be configurable (default x=2; may be increased, e.g., to 5).
2. The legal element range shall be configurable:

   1. default: 0~9
   2. configurable to an integer interval (example: -3~20)
   3. enforced for both input validation and random generation

## 14. Engineering Deliverables

1. The convolution module shall support reporting measured test **cycle count**.
2. The project shall report resource usage (e.g., LUT/Register) and test clock frequency (example shown: 100MHz).
3. Code shall follow basic coding rules: structural modeling, necessary comments, parameterization, and proper always-block usage.
