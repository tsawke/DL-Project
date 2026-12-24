/**
 * Matrix Calculator Web UI Controller
 * Handles Serial Communication and UI Logic
 */

/**
 * SerialManager
 * Handles the Web Serial API connection to the FPGA.
 * Manages reading (RX) and writing (TX) streams.
 */
class SerialManager {
    constructor() {
        this.port = null;           // The SerialPort object
        this.reader = null;         // Stream reader
        this.writer = null;         // Stream writer
        this.isConnected = false;   // Connection status flag
        this.decoder = new TextDecoder(); // Byte to String decoder
        this.encoder = new TextEncoder(); // String to Byte encoder
        this.inputBuffer = '';      // Buffer for assembling partial lines
    }

    /**
     * Request port access and open logical connection.
     * Uses 115200 baud to match FPGA logic.
     */
    async connect() {
        try {
            // Prompt user to select a device
            this.port = await navigator.serial.requestPort();
            // Open port with matching baud rate
            await this.port.open({ baudRate: 115200 });
            this.isConnected = true;
            this.startReading(); // Start background read loop
            return true;
        } catch (error) {
            console.error('Connection failed:', error);
            UIManager.log(`SYS_ERR: ${error.message}`, 'system');
            alert(`CONNECT FAILED: ${error.message}\nCheck if PuTTY/Vivado is interfering.`);
            return false;
        }
    }

    async disconnect() {
        if (this.reader) {
            await this.reader.cancel();
            this.reader = null;
        }
        if (this.port) {
            await this.port.close();
            this.port = null;
        }
        this.isConnected = false;
    }

    /**
     * Main Read Loop
     * continuously reads bytes from the serial port and decodes them.
     */
    async startReading() {
        while (this.port.readable && this.isConnected) {
            try {
                this.reader = this.port.readable.getReader();
                while (true) {
                    const { value, done } = await this.reader.read();
                    if (done) break; // Stream closed
                    this.handleData(this.decoder.decode(value));
                }
            } catch (error) {
                console.error('Read error:', error);
                this.disconnect();
                break;
            } finally {
                this.reader.releaseLock();
            }
        }
    }

    /**
     * Process incoming raw data chunks.
     * Appends to buffer and splits by newlines to ensure full lines are processed.
     * @param {string} data - Raw chunk from serial stream
     */
    handleData(data) {
        this.inputBuffer += data;
        // Split by newline (handle CRLF or LF)
        let lines = this.inputBuffer.split(/\r?\n/);
        // The last element is potentially partial, so save it back to buffer
        this.inputBuffer = lines.pop();

        lines.forEach(line => {
            if (line.trim().length > 0) {
                UIManager.log(line, 'rx'); // Pass full line to UI
            }
        });
    }

    async send(data) {
        if (!this.port || !this.port.writable) return;
        const writer = this.port.writable.getWriter();
        try {
            await writer.write(this.encoder.encode(data));
        } finally {
            writer.releaseLock();
        }
    }
}

/**
 * SlotManager
 * Manages the client-side "Shadow State" of matrix slots.
 * Keeps track of what matrices are (likely) stored in the FPGA memory
 * based on user inputs and operations.
 */
const SlotManager = {
    // Size-based storage: Map of 'MxN' -> [{m, n, id, data}, ...]
    // Each size can have up to MAX_PER_SIZE matrices (Slot 0, Slot 1)
    storage: new Map(),
    MAX_PER_SIZE: 2,   // Matches FPGA logic (Slot 0 and Slot 1 per size)
    nextId: 1,         // Simulates FPGA's auto-incrementing ID

    // Legacy slots for simple verification compatibility
    slots: [null, null],

    /**
     * Updates the UI "System Memory (Shadow)" panel.
     * Shows which matrices are currently active for the selected dimensions.
     */
    updateGUI() {
        const el0 = document.getElementById('slot-0');
        const el1 = document.getElementById('slot-1');
        if (!el0 || !el1) return;

        // Get shadow-specific dimension (separate from input dimensions)
        const shadowM = document.getElementById('shadow-m');
        const shadowN = document.getElementById('shadow-n');
        // Default to 3x3 if inputs are empty
        const m = shadowM ? (parseInt(shadowM.value) || 3) : 3;
        const n = shadowN ? (parseInt(shadowN.value) || 3) : 3;
        const key = `${m}x${n}`;

        // Retrieve stored matrices for this size
        const sizeData = this.storage.get(key) || [];

        // Update count display
        const countEl = document.getElementById('shadow-count');
        if (countEl) {
            countEl.textContent = `${sizeData.length}/${this.MAX_PER_SIZE} stored`;
        }

        // Helper to update a single slot card
        const updateSlot = (el, mat, index) => {
            const content = el.querySelector('.slot-content');
            const dim = el.querySelector('.slot-dim');
            const label = el.querySelector('.slot-label');

            if (mat) {
                let text = '';
                // Preview first 5x5 elements
                for (let r = 0; r < Math.min(mat.m, 5); r++) {
                    for (let c = 0; c < Math.min(mat.n, 5); c++) {
                        text += String(mat.data[r * mat.n + c]).padStart(4, ' ');
                    }
                    text += '\n';
                }
                content.textContent = text;
                content.className = 'slot-content';
                dim.textContent = `${mat.m}x${mat.n}`;
                label.textContent = `M#${mat.id} (${key} #${index + 1})`;
            } else {
                content.textContent = 'EMPTY';
                content.className = 'slot-content empty';
                dim.textContent = '';
                label.textContent = `${key} #${index + 1}`;
            }
        };

        // Update both slots
        updateSlot(el0, sizeData[0], 0);
        updateSlot(el1, sizeData[1], 1);

        // Update legacy slots for verification logic
        this.slots[0] = sizeData[0] || null;
        this.slots[1] = sizeData[1] || null;
    },

    save(matrix) {
        const key = `${matrix.m}x${matrix.n}`;
        if (!this.storage.has(key)) {
            this.storage.set(key, []);
        }
        const arr = this.storage.get(key);

        // Assign ID
        matrix.id = this.nextId++;

        // FIFO overwrite when at limit
        if (arr.length >= this.MAX_PER_SIZE) {
            arr.shift();  // Remove oldest
        }
        arr.push(matrix);

        this.updateGUI();
    },

    getBySize(m, n, index = 0) {
        const key = `${m}x${n}`;
        const arr = this.storage.get(key);
        if (!arr || index >= arr.length) return null;
        return arr[index];
    },

    getAllSizes() {
        const result = [];
        for (const [key, arr] of this.storage) {
            const [m, n] = key.split('x').map(Number);
            result.push({ m, n, count: arr.length });
        }
        return result;
    },

    reset() {
        this.storage.clear();
        this.nextId = 1;
        this.slots = [null, null];
        this.updateGUI();
    },

    // RX Capture State
    rxBuffer: [],
    lastRxTime: 0,
    pendingM: 0,
    pendingN: 0,

    processRxLine(nums) {
        const now = Date.now();
        if (now - this.lastRxTime > 2000) {
            this.rxBuffer = [];
            // Use dimensions from input fields
            this.pendingM = parseInt(document.getElementById('dim-m').value) || 3;
            this.pendingN = parseInt(document.getElementById('dim-n').value) || 3;
        }
        this.lastRxTime = now;

        this.rxBuffer.push(...nums);
        const total = this.pendingM * this.pendingN;

        if (this.rxBuffer.length >= total) {
            // Check current mode - only store for input/gen/echo modes
            const op = document.getElementById('op-select').value;
            const shouldStore = ['input', 'gen', 'echo'].includes(op);

            if (shouldStore) {
                // Capture complete matrix to shadow storage
                const matrix = {
                    m: this.pendingM,
                    n: this.pendingN,
                    data: this.rxBuffer.slice(0, total)
                };
                this.save(matrix);
                console.log(`Stored matrix ${this.pendingM}x${this.pendingN} (mode: ${op})`);
            } else {
                // Operation result - don't store, just log
                console.log(`Received result (mode: ${op}), not storing in shadow`);
            }

            // Keep remaining data for next matrix
            this.rxBuffer = this.rxBuffer.slice(total);
        }
    }
};

/**
 * UIManager
 * Central controller for DOM interactions, Event Listeners, and Logging.
 */
const UIManager = {
    serial: new SerialManager(),

    /**
     * Initialize the Application.
     * Sets up event listeners for buttons, inputs, and modals.
     */
    init() {
        document.getElementById('connect-btn').addEventListener('click', () => this.toggleConnection());
        document.getElementById('gen-grid-btn').addEventListener('click', () => this.generateInputGrid());
        document.getElementById('rand-grid-btn').addEventListener('click', () => this.randomFillGrid());
        document.getElementById('fpga-gen-btn').addEventListener('click', () => {
            const m = parseInt(document.getElementById('dim-m').value) || 3;
            const n = parseInt(document.getElementById('dim-n').value) || 3;
            this.sendQuickCommand(`${m} ${n} 2`);

            // Simulate Shadow State (since FPGA doesn't echo data immediately)
            const dummyData = Array(m * n).fill('?');
            SlotManager.slots[0] = { m, n, data: dummyData };
            SlotManager.slots[1] = { m, n, data: dummyData };
            SlotManager.updateGUI();
            this.log(`SYS: Shadow State updated for ${m}x${n} Random Matrices`, 'system');
        });
        document.getElementById('send-btn').addEventListener('click', () => this.sendMatrix());
        document.getElementById('clear-btn').addEventListener('click', () => this.generateInputGrid());
        document.getElementById('clear-log-btn').addEventListener('click', () => this.clearLog());

        document.getElementById('op-select').addEventListener('change', () => {
            HelpManager.updateHint();
        });
        document.getElementById('help-btn').addEventListener('click', () => HelpManager.toggleModal());

        document.querySelectorAll('.close-modal').forEach(btn => {
            btn.addEventListener('click', (e) => {
                const target = e.target.dataset.target || 'help-modal';
                document.getElementById(target).classList.add('hidden');
            });
        });

        document.querySelector('.hint-header').addEventListener('click', () => HelpManager.toggleHint());

        document.getElementById('verify-details-btn').addEventListener('click', () => VerificationManager.showDetails());

        document.querySelectorAll('.cmd-chip').forEach(btn => {
            btn.addEventListener('click', (e) => this.sendQuickCommand(e.target.dataset.cmd));
        });

        document.getElementById('manual-send-btn').addEventListener('click', () => {
            const input = document.getElementById('manual-cmd-input');
            if (input.value.trim()) {
                this.sendQuickCommand(input.value.trim());
                input.value = '';
            }
        });

        // Update slot display when shadow dimensions change
        document.getElementById('shadow-m').addEventListener('change', () => SlotManager.updateGUI());
        document.getElementById('shadow-n').addEventListener('change', () => SlotManager.updateGUI());

        this.generateInputGrid();
        HelpManager.updateHint();
        SlotManager.updateGUI();
    },

    async toggleConnection() {
        const btn = document.getElementById('connect-btn');
        const status = document.getElementById('connection-status');

        if (this.serial.isConnected) {
            await this.serial.disconnect();
            status.textContent = 'OFFLINE';
            status.className = 'value disconnected';
            btn.querySelector('.btn-content').textContent = 'INITIALIZE LINK';
        } else {
            const success = await this.serial.connect();
            if (success) {
                status.textContent = 'ERECTED';
                status.className = 'value connected';
                btn.querySelector('.btn-content').textContent = 'TERMINATE LINK';
                this.log('UPLINK ESTABLISHED - READY FOR DATA', 'system');
            }
        }
    },

    generateInputGrid() {
        const m = parseInt(document.getElementById('dim-m').value) || 3;
        const n = parseInt(document.getElementById('dim-n').value) || 3;
        const container = document.getElementById('matrix-input-container');

        container.innerHTML = '';
        const grid = document.createElement('div');
        grid.className = 'matrix-grid';
        grid.style.gridTemplateColumns = `repeat(${n}, 1fr)`;

        for (let i = 0; i < m * n; i++) {
            const input = document.createElement('input');
            input.type = 'number';
            input.className = 'matrix-cell';
            input.value = 0;
            grid.appendChild(input);
        }
        container.appendChild(grid);
    },

    randomFillGrid() {
        const inputs = document.querySelectorAll('#matrix-input-container .matrix-cell');
        inputs.forEach(input => {
            input.value = Math.floor(Math.random() * 10); // 0-9 only
        });
    },

    async sendMatrix() {
        if (!this.serial.isConnected) {
            alert('SYSTEM OFFLINE: PLEASE CONNECT DEVICE');
            return;
        }

        const inputs = document.querySelectorAll('#matrix-input-container .matrix-cell');
        const m = parseInt(document.getElementById('dim-m').value);
        const n = parseInt(document.getElementById('dim-n').value);

        // Soft validation warnings (frontend is relaxed, backend enforces)
        if (m < 1 || m > 5 || n < 1 || n > 5) {
            this.log(`WARN: Dimensions must be 1-5. FPGA may reject (LED7=ON).`, 'system');
        }

        let matrixData = [];
        let dataStr = `${m} ${n} `;
        let hasInvalidValue = false;

        inputs.forEach(input => {
            const val = parseInt(input.value) || 0;
            if (val < 0 || val > 9) hasInvalidValue = true;
            matrixData.push(val);
            dataStr += val + ' ';
        });

        if (hasInvalidValue) {
            this.log(`WARN: Values must be 0-9. FPGA may reject invalid entries (LED7=ON).`, 'system');
        }

        VerificationManager.addInput({ m, n, data: matrixData });

        dataStr += '\r\n';
        this.log(`TX: [DIM] ${m}x${n} [DATA] ${inputs.length} ITEMS`, 'tx');
        await this.serial.send(dataStr);
    },

    async sendQuickCommand(cmd) {
        if (!this.serial.isConnected) return;
        if (!cmd) return; // Guard against undefined cmd

        // Handle Special Functions
        if (cmd.startsWith('FUNC:')) {
            const func = cmd.split(':')[1];
            if (func === 'RAND_GEN') {
                const r = Math.floor(Math.random() * 5) + 1;
                const c = Math.floor(Math.random() * 5) + 1;
                cmd = `${r} ${c} 2`;
                this.log(`SYS: Generatin random size ${r}x${c}`, 'system');
            } else if (func === 'ID_3x3') {
                cmd = `3 3 1 0 0 0 1 0 0 0 1`;
            }
        }

        if (cmd.includes("1 1 1")) { // Simple check for ONES KER
            VerificationManager.addInput({ m: 3, n: 3, data: Array(9).fill(1) });
        }

        this.log(`TX: ${cmd}`, 'tx');
        await this.serial.send(cmd + '\r\n');
    },

    // Echo state machine
    isEchoMode: false,
    echoRowsExpected: 0,
    echoRowsCounted: 0,
    echoOperandsPending: 0,  // How many operand echoes to expect (1 for unary ops, 2 for binary ops)

    log(msg, type) {
        const term = document.getElementById('terminal-output');
        // Allow single numbers (convolution output) if strictly numeric
        const isMatrixRow = /^[\d\-\s]+$/.test(msg.trim()) && msg.trim().length > 0;

        const div = document.createElement('div');
        div.className = `log-line ${type}`;

        const trimmed = msg.trim();

        // Detect operand echo headers:
        // "A:#1" or "A=M#1" - first operand (for binary ops)
        // "B:#2" or "B=M#2" - second operand (for binary ops) or kernel (for conv)
        // These headers often include dimension info like "A:M#1 (3x3)"
        const echoHeaderMatch = trimmed.match(/^([AB])[=:](?:M)?#(\d+)(?:\s*\((\d+)x(\d+)\))?/);
        if (echoHeaderMatch) {
            const operand = echoHeaderMatch[1]; // 'A' or 'B'
            const dimM = echoHeaderMatch[3] ? parseInt(echoHeaderMatch[3]) : 3;

            this.isEchoMode = true;
            this.echoRowsExpected = dimM;  // Use actual dimension, default to 3
            this.echoRowsCounted = 0;

            // For binary ops, A header means we'll also expect B header later
            if (operand === 'A') {
                this.echoOperandsPending = 2;
            } else {
                // B header alone (e.g., conv single-operand mode)
                this.echoOperandsPending = 1;
            }

            console.log(`Echo header detected: ${operand}, expecting ${this.echoRowsExpected} rows, operands pending: ${this.echoOperandsPending}`);
        }

        // Detect scalar echo "S=X" or "S=-X"
        if (/^S=\-?\d+/.test(trimmed)) {
            // Scalar doesn't have matrix rows to skip
            this.isEchoMode = true;
            this.echoRowsExpected = 0;
            this.echoRowsCounted = 0;
            this.echoOperandsPending = 0;
            // Immediately exit echo mode for scalar (no rows to skip)
            this.isEchoMode = false;
        }

        // Detect CYCLES header (appears after conv result)
        if (/^CYCLES:\d+/.test(trimmed)) {
            this.isEchoMode = false;
            this.echoOperandsPending = 0;
        }

        // Count echo matrix rows
        if (this.isEchoMode && isMatrixRow && this.echoRowsExpected > 0) {
            this.echoRowsCounted++;
            console.log(`Echo row ${this.echoRowsCounted}/${this.echoRowsExpected}`);

            // Check if we finished this operand's echo
            if (this.echoRowsCounted >= this.echoRowsExpected) {
                this.echoOperandsPending--;
                console.log(`Finished one operand echo, ${this.echoOperandsPending} operands remaining`);

                if (this.echoOperandsPending <= 0) {
                    // All operand echoes done - STAY in echo mode for THIS row only
                    // Exit will happen AFTER this row is processed
                    // Mark for delayed exit
                    this._exitEchoAfterThisRow = true;
                } else {
                    // More operands coming, reset counter (next header will set new expected)
                    this.echoRowsCounted = 0;
                    this.echoRowsExpected = 3; // Default until next header
                }
            }
        }

        // Explicit result headers force exit from echo mode
        if (/^M#\d+:|^RESULT:|^C:|^\[OK\]|^---/.test(trimmed)) {
            this.isEchoMode = false;
            this.echoOperandsPending = 0;
            this._exitEchoAfterThisRow = false;
        }

        if (trimmed.startsWith('M#')) {
            SlotManager.rxBuffer = []; // Reset buffer on new matrix header
        }

        if (isMatrixRow && type === 'rx') {
            div.className += ' matrix-row';
            const nums = trimmed.split(/\s+/).map(Number);
            nums.forEach(num => {
                const cell = document.createElement('span');
                cell.className = 'matrix-cell';
                cell.textContent = num;
                div.appendChild(cell);
            });

            // Only trigger verification for actual results, not echo
            // Key fix: Check echo mode BEFORE processing, so this row is correctly classified
            if (!this.isEchoMode) {
                VerificationManager.checkResult(nums);
            }
            SlotManager.processRxLine(nums); // Capture to Shadow State
        } else {
            div.textContent = msg;
        }

        term.appendChild(div);
        term.scrollTop = term.scrollHeight;

        // Delayed exit from echo mode (after the last echo row was processed)
        if (this._exitEchoAfterThisRow && isMatrixRow) {
            this.isEchoMode = false;
            this._exitEchoAfterThisRow = false;
            console.log('Exited echo mode after last echo row');
        }
    },

    clearLog() {
        document.getElementById('terminal-output').innerHTML = '<div class="log-line system">LOG CLEARED</div>';
        VerificationManager.reset();
        SlotManager.reset();
    }
};

const HelpManager = {
    toggleModal() {
        const el = document.getElementById('help-modal');
        el.classList.toggle('hidden');
    },

    toggleHint() {
        const container = document.querySelector('.hint-container');
        container.classList.toggle('collapsed');
    },

    updateHint() {
        const op = document.getElementById('op-select').value;
        const hintEl = document.getElementById('smart-hint-text');

        // Clean hints (no indentation)
        const hints = {
            'input': `MODE: INPUT (SW:000)
1. **ENTER MODE**: SW[7:5]=000 -> Press S0.
2. **FORMAT**: Single line: M N e1 e2 e3...
   - M=rows (1-5), N=cols (1-5)
   - Elements: -999 to 999 (negative values supported)
   - Missing elements filled with 0
3. **SEND**: Type in terminal or use Quick Board.
4. **ERROR**: LED7 ON = Invalid Dim or Value.
5. **OUTPUT**: Matrix saved with auto ID (M#1, M#2...).`,

            'echo': `MODE: ECHO/DISPLAY (SW:010)
1. **ENTER MODE**: SW[7:5]=010 -> Press S0.
2. **FILTER (Optional)**: Send "M N" to show only MxN matrices.
   Or press S0 directly to show ALL matrices.
3. **STATS**: Shows count per size (e.g. 3x3x2).
4. **OUTPUT**: Displays stored matrices with IDs.
5. **NOTE**: Size-based storage (max 2 per size).`,

            'gen': `MODE: RANDOM GEN (SW:001)
1. **ENTER MODE**: SW[7:5]=001 -> Press S0.
2. **SETUP**: Set "DIMENSIONS" (e.g. 3x3).
3. **EXECUTE**: Click "FPGA AUTO-GEN".
   - Sends "M N 2" command.
   - Board generates 2 random matrices.
4. **ALLOCATION**: Smart Scan (Reuses matching, then Empty).
5. **OVERWRITE**: Only overwrites if ALL 16 slots full/mismatched.
6. **VERIFY**: Use Mode 010 (Echo) to display slots.`,

            'config': `MODE: SYSTEM CONFIG (SW:100)
1. **ENTER MODE**: SW[7:5]=100 -> Press S0.
2. **INPUT 4 VALUES** (via UART, one at a time):
   - **Value 1**: Max matrices per size (1-5)
   - **Value 2**: Min element value (e.g. -9)
   - **Value 3**: Max element value (e.g. 9)
   - **Value 4**: Countdown timer (5-15 seconds)
3. **APPLY**: After 4th value, config is applied.
4. **NOTE**: Timer value clamped to 5-15s range.
5. **NEGATIVE VALUES**: Min can be negative (-999 to 999).`,

            'add': `MODE: ADDITION (SW:011 -> SW:001)
1. **PREP**: Store 2 same-size matrices.
2. **CALC MODE**: SW[7:5]=011 -> Press S0.
3. **OP SELECT**: SW[7:5]=001 (Add) -> Press S0.
4. **SELECT** (2 ways):
   a) **AUTO**: Press S0 directly
   b) **MANUAL**: Send M N X twice:
      - M=rows, N=cols, X=index (1 or 2)
      - Example: 3 3 1 -> first 3x3 matrix
5. **ECHO**: Selected matrix contents displayed before calc.
6. **POST-OP**: After result, SW[7:5] selects next action:
   - 0-4: Continue/Switch operation type
   - 5-7: Return to main menu`,

            'mult': `MODE: MATMUL (SW:011 -> SW:011)
1. **PREP**: Store A (MxK) and B (KxN).
2. **CALC MODE**: SW[7:5]=011 -> Press S0.
3. **OP SELECT**: SW[7:5]=011 (MatMul) -> S0.
4. **SELECT**: AUTO (S0) or Manual (M N X x2).
5. **ECHO**: Operand contents shown after selection.
6. **POST-OP**: SW[7:5] = 0-4 continue, 5-7 exit.`,

            'scalar': `MODE: SCALAR (SW:011 -> SW:010)
1. **PREP**: Store Matrix.
2. **CALC MODE**: SW[7:5]=011 -> Press S0.
3. **OP SELECT**: SW[7:5]=010 (Scalar) -> S0.
4. **SELECT**:
   a) **AUTO**: S0 (uses pseudo-random scalar 0-9)
   b) **MANUAL**:
      - Send M N X (Select Matrix)
      - Wait for matrix echo display
      - Set SW[3:0] (Scalar Value), Press S0
5. **POST-OP**: SW[7:5] = 0-4 continue, 5-7 exit.`,

            'trans': `MODE: TRANSPOSE (SW:011 -> SW:000)
1. **PREP**: Store Matrix to transpose.
2. **CALC MODE**: SW[7:5]=011 -> Press S0.
3. **OP SELECT**: SW[7:5]=000 (Trans) -> S0.
4. **SELECT**: AUTO (S0) or Manual (M N X).
5. **ECHO**: Matrix contents displayed before calc.
6. **RESULT**: Watch Terminal (NxM output).
7. **POST-OP**: SW[7:5] = 0-4 continue, 5-7 exit.`,

            'conv': `MODE: CONVOLUTION (SW:011 -> SW:100)
1. **PREP**: Store 3x3 Kernel.
2. **CALC MODE**: SW[7:5]=011 -> Press S0.
3. **OP SELECT**: SW[7:5]=100 (Conv) -> S0.
4. **SELECT**:
   a) **AUTO**: S0 (Auto-picks 2 ops)
   b) **MANUAL**: Single Selection = KERNEL (B).
      - Image (A) is fixed to Slot 0.
      - Select the Kernel via M N X.
5. **ECHO**: Kernel contents displayed.
6. **OUTPUT**: 80 values (8x10). (HW Logic Validated).
7. **POST-OP**: SW[7:5] = 0-4 continue, 5-7 exit.`,

            'error': `ERROR RECOVERY (During Countdown)
1. **ON ERROR**: LED7 ON, countdown starts.
2. **RE-INPUT**: During countdown, send M N X.
3. **CONFIRM**: Press S0 to validate new operand.
   - If valid -> proceeds to calculation.
   - If invalid -> error restarts countdown.
4. **TIMEOUT**: If no input, returns to operand select.
5. **ABORT**: Press S0 without input -> main menu.`,

            'global': `GLOBAL SHORTCUTS
1. **S1 (Return)**: Press S1 at ANY time to abort
   current operation and return to main menu.
   - Works from any state except reset.
   - Clears error flags and operation state.
   - Displays "[MENU]" in terminal.
2. **S0 (Confirm)**: Context-sensitive confirm.
3. **SW[7:5]**: Mode selection switches.`
        };

        let text = hints[op] || 'Select an operation to see instructions.';
        text = text.trim();
        text = text.replace(/^\s+/gm, '');
        text = text.replace(/\*\*(.*?)\*\*/g, '<b>$1</b>');
        hintEl.innerHTML = text;
    }
};

/**
 * MatrixMath
 * Javascript implementation of the FPGA's matrix operations.
 * Used to calculate the "Expected Result" for verification.
 */
const MatrixMath = {
    // Basic element-wise addition
    add: (A, B) => A.data.map((v, i) => v + (B.data[i] || 0)),

    // Matrix Multiplication (O(N^3))
    mult: (A, B) => {
        if (A.n !== B.m) return null;
        let C = new Array(A.m * B.n).fill(0);
        for (let r = 0; r < A.m; r++) {
            for (let c = 0; c < B.n; c++) {
                let sum = 0;
                for (let k = 0; k < A.n; k++) {
                    sum += A.data[r * A.n + k] * B.data[k * B.n + c];
                }
                C[r * B.n + c] = sum;
            }
        }
        return C;
    },

    // Scalar Multiplication
    // 'B' is treated as a 1x1 matrix containing the scalar value
    scalar: (A, B) => {
        const s = B.data[0];
        return A.data.map(v => v * s);
    },

    // Matrix Transpose
    transpose: (A) => {
        let C = new Array(A.m * A.n).fill(0);
        for (let r = 0; r < A.m; r++) {
            for (let c = 0; c < A.n; c++) {
                C[c * A.m + r] = A.data[r * A.n + c];
            }
        }
        return C;
    },

    // ROM Image Data (10x12) from input_image_rom.v
    // Exact copy of the hardware ROM content for prediction
    ROM_IMAGE: [
        3, 7, 2, 9, 0, 5, 1, 8, 4, 6, 3, 2,
        8, 1, 6, 4, 7, 3, 9, 0, 5, 2, 8, 1,
        4, 9, 0, 2, 6, 8, 3, 5, 7, 1, 4, 9,
        7, 3, 8, 5, 1, 4, 9, 2, 0, 6, 7, 3,
        2, 6, 4, 0, 8, 7, 5, 3, 1, 9, 2, 4,
        9, 0, 7, 3, 5, 2, 8, 6, 4, 1, 9, 0,
        5, 8, 1, 6, 4, 9, 2, 7, 3, 0, 5, 8,
        1, 4, 9, 2, 7, 0, 6, 8, 5, 3, 1, 4,
        6, 2, 5, 8, 3, 1, 7, 4, 9, 0, 6, 2,
        0, 7, 3, 9, 5, 6, 4, 1, 8, 2, 0, 7
    ],
    conv: (Img, Ker) => {
        // Img is ignored (uses internal ROM)
        // Ker must be 3x3
        if (!Ker || Ker.m !== 3 || Ker.n !== 3) return null;

        const ROM = MatrixMath.ROM_IMAGE;
        const imgW = 12;
        const imgH = 10;
        const outW = 10; // 12 - 3 + 1
        const outH = 8;  // 10 - 3 + 1

        let C = new Array(outW * outH).fill(0);

        for (let r = 0; r < outH; r++) {
            for (let c = 0; c < outW; c++) {
                let sum = 0;
                for (let kr = 0; kr < 3; kr++) {
                    for (let kc = 0; kc < 3; kc++) {
                        // ROM index: (r+kr)*12 + (c+kc)
                        // Kernel index: kr*3 + kc
                        const pixel = ROM[(r + kr) * imgW + (c + kc)];
                        const weight = Ker.data[kr * 3 + kc];
                        sum += pixel * weight;
                    }
                }
                C[r * outW + c] = sum;
            }
        }
        return C;
    }
};

/**
 * VerificationManager
 * Orchestrates the "Hardware vs Software" verification.
 * 1. Tracks inputs sent to FPGA.
 * 2. Predicts result using MatrixMath.
 * 3. Compares prediction with actual UART return data.
 */
const VerificationManager = {
    inputs: [],         // Queue of recent input matrices
    lastCalc: null,     // Details of the last complete operation
    resultBuffer: [],   // Accumulates incoming result rows

    // ... (rest of object unchanged until checkResult)

    reset() {
        this.inputs = [];
        this.lastCalc = null;
        this.resultBuffer = [];
        this.updateStatus('PENDING');
        const btn = document.getElementById('verify-details-btn');
        if (btn) btn.classList.add('hidden');
        SlotManager.reset();
    },

    addInput(matrix) {
        this.inputs.push(matrix);
        SlotManager.save(matrix);
        if (this.inputs.length > 2) this.inputs.shift();
    },

    updateStatus(status, isMatch) {
        const el = document.getElementById('verify-status');
        const btn = document.getElementById('verify-details-btn');
        el.textContent = status;

        if (status === 'PENDING') {
            el.className = 'value-text';
            if (btn) btn.classList.add('hidden');
        } else if (isMatch) {
            el.className = 'value-text success';
            el.style.color = '#00ff00';
            if (btn) btn.classList.remove('hidden');
        } else {
            el.className = 'value-text error';
            el.style.color = '#ff0000';
            if (btn) btn.classList.remove('hidden');
        }
    },

    checkResult(rowNums) {
        const op = document.getElementById('op-select').value;

        // Skip verification for non-compute operations
        if (['input', 'gen', 'echo'].includes(op)) {
            this.updateStatus('N/A (Display Mode)');
            return;
        }

        if (!this.resultBuffer) this.resultBuffer = [];
        this.resultBuffer.push(...rowNums);

        // Use inputs if available, otherwise fall back to SlotManager slots
        let inputs = this.inputs;
        if (inputs.length === 0 && SlotManager.slots[0]) {
            // Use slot data if no manual inputs
            inputs = SlotManager.slots.filter(s => s !== null);
        }

        if (inputs.length === 0) {
            console.log('Verification: No inputs available');
            this.updateStatus('AWAITING DATA');
            return;
        }

        let expected = null;
        let B = inputs[inputs.length - 1];
        let A = inputs.length > 1 ? inputs[inputs.length - 2] : null;

        console.log(`Verification Check: Op=${op} Inputs=`, inputs.length);

        try {
            switch (op) {
                case 'add': if (A && B) expected = MatrixMath.add(A, B); break;
                case 'mult': if (A && B) expected = MatrixMath.mult(A, B); break;
                case 'scalar': if (A && B) expected = MatrixMath.scalar(A, B); break;
                case 'trans': if (B) { expected = MatrixMath.transpose(B); A = B; B = null; } break;
                case 'conv': if (B) { expected = MatrixMath.conv(null, B); A = null; } break;
            }
        } catch (e) { console.error('Verification Math Error:', e); }

        if (!expected) {
            console.log('Verification: Could not calculate expected result');
            this.updateStatus('NEED OPERANDS');
            return;
        }

        if (this.resultBuffer.length < expected.length) {
            this.updateStatus(`RECEIVING... (${this.resultBuffer.length}/${expected.length})`);
            return;
        }

        const received = this.resultBuffer.slice(0, expected.length);
        const isMatch = JSON.stringify(received) === JSON.stringify(expected);

        this.lastCalc = { op, A, B, expected, received, match: isMatch };

        console.log(`Verification Result: Match=${isMatch}`, { expected, received });

        if (isMatch) {
            this.updateStatus('MATCH CONFIRMED', true);
            this.resultBuffer = [];
        } else {
            this.updateStatus('MISMATCH', false);
        }
    },

    showDetails() {
        if (!this.lastCalc) return;
        const { op, A, B, expected, received, match } = this.lastCalc;
        const modal = document.getElementById('verify-modal');
        const content = document.getElementById('verify-modal-content');

        const fmtMat = (m) => {
            if (!m) return 'N/A';
            let s = `Dim: ${m.m}x${m.n}\n`;
            for (let i = 0; i < m.data.length; i++) {
                s += String(m.data[i]).padStart(4, ' ');
                if ((i + 1) % m.n === 0) s += '\n';
            }
            return s;
        };

        const fmtArrMat = (arr, refM) => {
            if (!arr || arr.length === 0) return 'NO DATA';

            let width = 0;
            if (op === 'trans' && A) width = A.m;
            else if (A && A.n) width = A.n;
            if (op === 'mult' && B) width = B.n;
            if (width === 0) width = Math.ceil(Math.sqrt(arr.length));

            let s = '';
            for (let i = 0; i < arr.length; i++) {
                s += String(arr[i]).padStart(4, ' ');
                if ((i + 1) % width === 0) s += '\n';
            }
            return s;
        };

        const generateSteps = () => {
            if (!expected) return 'Calculation pending...';
            let steps = '';

            if (op === 'add') {
                for (let i = 0; i < expected.length; i++) {
                    let sign = op === 'add' ? '+' : '-';
                    steps += `[${Math.floor(i / A.n)},${i % A.n}]: ${A.data[i]} ${sign} ${B.data[i]} = ${expected[i]}\n`;
                }
            } else if (op === 'mult' && A && B) {
                for (let r = 0; r < A.m; r++) {
                    for (let c = 0; c < B.n; c++) {
                        let sum = 0;
                        let formula = '';
                        for (let k = 0; k < A.n; k++) {
                            let v1 = A.data[r * A.n + k];
                            let v2 = B.data[k * B.n + c];
                            formula += `(${v1}*${v2}) + `;
                            sum += v1 * v2;
                        }
                        formula = formula.slice(0, -3);
                        steps += `C[${r}][${c}]: ${formula} = ${sum}\n`;
                    }
                }
            } else if (op === 'scalar' && A && B) {
                const s = B.data[0];
                for (let i = 0; i < A.data.length; i++) {
                    steps += `[${Math.floor(i / A.n)},${i % A.n}]: ${A.data[i]} * ${s} = ${expected[i]}\n`;
                }
            } else if (op === 'conv' && B) {
                // Show first few and last few calculations to avoid huge text
                const ROM = MatrixMath.ROM_IMAGE;
                const K = B;
                const rows = 8, cols = 10;

                let count = 0;
                for (let r = 0; r < rows; r++) {
                    for (let c = 0; c < cols; c++) {
                        if (count < 3 || count >= 78) { // Show first 3 and last 2
                            let formula = '';
                            let sum = 0;
                            for (let kr = 0; kr < 3; kr++) {
                                for (let kc = 0; kc < 3; kc++) {
                                    const pix = ROM[(r + kr) * 12 + (c + kc)];
                                    const kVal = K.data[kr * 3 + kc];
                                    formula += `(${pix}*${kVal}) + `;
                                    sum += pix * kVal;
                                }
                            }
                            formula = formula.slice(0, -3);
                            steps += `Out[${r},${c}]: ${formula} = ${sum}\n`;
                        } else if (count === 3) {
                            steps += `... (skipping intermediate steps) ...\n`;
                        }
                        count++;
                    }
                }
            }

            if (!steps) steps = 'Calculation steps not available for this operation.';
            return steps;
        };

        let html = `
            <h4>OPERATION: ${op.toUpperCase()}</h4>
            <div class="compare-grid">
                <div class="compare-col">
                    <h5>Operand A</h5>
                    <div class="compare-matrix">${fmtMat(A)}</div>
                </div>
                <div class="compare-col">
                    <h5>Operand B</h5>
                    <div class="compare-matrix">${fmtMat(B)}</div>
                </div>
            </div>
            
             <div class="compare-col" style="margin-top:10px;">
                <h5>Calculation Logic (Detailed)</h5>
                <div class="compare-matrix">${generateSteps()}</div>
            </div>

            <div class="compare-grid">
                <div class="compare-col">
                    <h5>Expected Result (Ref)</h5>
                    <div class="compare-matrix">${fmtArrMat(expected)}</div>
                </div>
                <div class="compare-col">
                    <h5>Received (FPGA)</h5>
                    <div class="compare-matrix ${match ? '' : 'diff-highlight'}">${fmtArrMat(received)}</div>
                </div>
            </div>
            <p><strong>Status:</strong> ${match ? 'MATCH CONFIRMED' : 'MISMATCH DETECTED'}</p>
        `;
        content.innerHTML = html;
        modal.classList.remove('hidden');
    },

    isArraySubset(sub, main) { return false; }
};

class ThemeManager {
    constructor() {
        this.select = document.getElementById('theme-select');
        this.select.addEventListener('change', (e) => this.setTheme(e.target.value));
        this.setTheme('cyberpunk');
    }

    setTheme(themeName) {
        document.body.setAttribute('data-theme', themeName);
        BackgroundEffect.setTheme(themeName);
    }
}

const BackgroundEffect = {
    canvas: null,
    ctx: null,
    particles: [],
    theme: 'cyberpunk',
    mouse: { x: null, y: null, radius: 150 },

    init() {
        this.canvas = document.getElementById('bg-canvas');
        if (!this.canvas) return;
        this.ctx = this.canvas.getContext('2d');
        this.resize();
        window.addEventListener('resize', () => this.resize());
        window.addEventListener('mousemove', (e) => { this.mouse.x = e.x; this.mouse.y = e.y; });
        window.addEventListener('mouseleave', () => { this.mouse.x = null; this.mouse.y = null; });
        this.createParticles();
        this.animate();
    },

    setTheme(theme) {
        this.theme = theme;
        if (this.canvas) this.createParticles();
    },

    resize() {
        if (!this.canvas) return;
        this.canvas.width = window.innerWidth;
        this.canvas.height = window.innerHeight;
    },

    createParticles() {
        if (!this.canvas) return;
        this.particles = [];
        const count = 100;
        for (let i = 0; i < count; i++) {
            this.particles.push({
                x: Math.random() * this.canvas.width,
                y: Math.random() * this.canvas.height,
                size: Math.random() * 2 + 1,
                speedX: (Math.random() - 0.5) * 1.5,
                speedY: (Math.random() - 0.5) * 1.5,
                density: (Math.random() * 30) + 1
            });
        }
    },

    animate() {
        if (!this.canvas || !this.ctx) return;
        this.ctx.clearRect(0, 0, this.canvas.width, this.canvas.height);
        let colorBase = '0, 243, 255';
        if (this.theme === 'matrix') colorBase = '0, 255, 0';
        if (this.theme === 'scifi-light') colorBase = '255, 136, 0';

        if (this.mouse.x != null) {
            const glow = this.ctx.createRadialGradient(this.mouse.x, this.mouse.y, 1, this.mouse.x, this.mouse.y, this.mouse.radius);
            glow.addColorStop(0, `rgba(${colorBase}, 0.2)`);
            glow.addColorStop(1, `rgba(${colorBase}, 0)`);
            this.ctx.fillStyle = glow;
            this.ctx.beginPath();
            this.ctx.arc(this.mouse.x, this.mouse.y, this.mouse.radius, 0, Math.PI * 2);
            this.ctx.fill();
        }

        for (let i = 0; i < this.particles.length; i++) {
            let p = this.particles[i];
            p.x += p.speedX; p.y += p.speedY;
            if (p.x < 0 || p.x > this.canvas.width) p.speedX *= -1;
            if (p.y < 0 || p.y > this.canvas.height) p.speedY *= -1;

            if (this.mouse.x != null) {
                let dx = this.mouse.x - p.x;
                let dy = this.mouse.y - p.y;
                let distance = Math.sqrt(dx * dx + dy * dy);
                if (distance < this.mouse.radius) {
                    const force = (this.mouse.radius - distance) / this.mouse.radius;
                    p.x -= (dx / distance) * force * p.density * 0.5;
                    p.y -= (dy / distance) * force * p.density * 0.5;
                }
            }

            this.ctx.fillStyle = `rgba(${colorBase}, 0.8)`;
            this.ctx.beginPath();
            this.ctx.arc(p.x, p.y, p.size, 0, Math.PI * 2);
            this.ctx.fill();

            for (let j = i; j < this.particles.length; j++) {
                let p2 = this.particles[j];
                let dx = p.x - p2.x;
                let dy = p.y - p2.y;
                let d = Math.sqrt(dx * dx + dy * dy);
                if (d < 100) {
                    this.ctx.beginPath();
                    this.ctx.strokeStyle = `rgba(${colorBase}, ${1 - d / 100})`;
                    this.ctx.moveTo(p.x, p.y);
                    this.ctx.lineTo(p2.x, p2.y);
                    this.ctx.stroke();
                }
            }
        }
        requestAnimationFrame(() => this.animate());
    }
};

window.addEventListener('load', () => {
    BackgroundEffect.init();
    UIManager.init();
    new ThemeManager();
    console.log('Matrix Core Systems Online');
});
