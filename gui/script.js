/**
 * Matrix Calculator Web UI Controller
 * Handles Serial Communication and UI Logic
 */

class SerialManager {
    constructor() {
        this.port = null;
        this.reader = null;
        this.writer = null;
        this.isConnected = false;
        this.decoder = new TextDecoder();
        this.encoder = new TextEncoder();
        this.inputBuffer = '';
    }

    async connect() {
        try {
            this.port = await navigator.serial.requestPort();
            await this.port.open({ baudRate: 115200 });
            this.isConnected = true;
            this.startReading();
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

    async startReading() {
        while (this.port.readable && this.isConnected) {
            try {
                this.reader = this.port.readable.getReader();
                while (true) {
                    const { value, done } = await this.reader.read();
                    if (done) break;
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

    handleData(data) {
        this.inputBuffer += data;
        let lines = this.inputBuffer.split(/\r?\n/);
        this.inputBuffer = lines.pop();

        lines.forEach(line => {
            if (line.trim().length > 0) {
                UIManager.log(line, 'rx');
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

const SlotManager = {
    currentSlot: 0,
    slots: [null, null], // Store {m, n, data}

    updateGUI() {
        this.slots.forEach((matrix, i) => {
            const el = document.getElementById(`slot-${i}`);
            if (!el) return;
            const content = el.querySelector('.slot-content');
            const dim = el.querySelector('.slot-dim');

            if (!matrix) {
                content.textContent = 'EMPTY';
                content.className = 'slot-content empty';
                dim.textContent = '';
            } else {
                let text = '';
                // Expanded Preview limits
                for (let r = 0; r < Math.min(matrix.m, 6); r++) {
                    for (let c = 0; c < Math.min(matrix.n, 8); c++) {
                        text += String(matrix.data[r * matrix.n + c]).padStart(3, ' ');
                    }
                    text += '\n';
                }
                if (matrix.m > 6 || matrix.n > 8) text += '...';

                content.textContent = text;
                content.className = 'slot-content';
                dim.textContent = `${matrix.m}x${matrix.n}`;
            }
        });
    },

    save(matrix) {
        if (!this.slots[0]) {
            this.slots[0] = matrix;
        } else if (!this.slots[1]) {
            this.slots[1] = matrix;
        } else {
            this.slots[0] = this.slots[1];
            this.slots[1] = matrix;
        }
        this.updateGUI();
    },

    reset() {
        this.slots = [null, null];
        this.updateGUI();
    },

    // RX Capture State
    rxBuffer: [],
    lastRxTime: 0,

    processRxLine(nums) {
        const now = Date.now();
        if (now - this.lastRxTime > 1000) this.rxBuffer = []; // Timeout reset
        this.lastRxTime = now;

        this.rxBuffer.push(...nums);

        // Check against current dimensions
        const m = parseInt(document.getElementById('dim-m').value) || 3;
        const n = parseInt(document.getElementById('dim-n').value) || 3;
        const total = m * n;

        if (this.rxBuffer.length === total) {
            // Check if this is Slot A or Slot B based on timing
            const isSequential = (Date.now() - (this.lastSlot0Time || 0) < 3000); // 3s window

            if (!isSequential) {
                // First matrix -> Slot A
                this.slots[0] = { m, n, data: [...this.rxBuffer] };
                this.lastSlot0Time = Date.now();
                UIManager.log(`SYS: Captured Slot A (${m}x${n})`, 'system');
            } else {
                // Second matrix in sequence -> Slot B
                this.slots[1] = { m, n, data: [...this.rxBuffer] };
                UIManager.log(`SYS: Captured Slot B (${m}x${n})`, 'system');
                this.lastSlot0Time = 0; // Reset
            }

            this.updateGUI();
            this.rxBuffer = [];
        } else if (this.rxBuffer.length > total) {
            this.rxBuffer = []; // Over-run, reset
        }
    }
};

const UIManager = {
    serial: new SerialManager(),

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

    log(msg, type) {
        const term = document.getElementById('terminal-output');
        const isMatrixRow = /^[\d\-\s]+$/.test(msg.trim()) && msg.trim().split(/\s+/).length > 2;

        const div = document.createElement('div');
        div.className = `log-line ${type}`;

        if (msg.trim().startsWith('M#')) {
            SlotManager.rxBuffer = []; // Reset buffer on new matrix header
        }

        if (isMatrixRow && type === 'rx') {
            div.className += ' matrix-row';
            const nums = msg.trim().split(/\s+/).map(Number);
            nums.forEach(num => {
                const cell = document.createElement('span');
                cell.className = 'matrix-cell';
                cell.textContent = num;
                div.appendChild(cell);
            });
            VerificationManager.checkResult(nums);
            SlotManager.processRxLine(nums); // Capture to Shadow State
        } else {
            div.textContent = msg;
        }

        term.appendChild(div);
        term.scrollTop = term.scrollHeight;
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
   - Elements follow, separated by space
   - Missing elements filled with 0
   - Extra elements ignored
3. **SEND**: Type in terminal or use Quick Board.
4. **ERROR**: LED7 ON = invalid input, re-enter entire line.
5. **OUTPUT**: Matrix saved with auto ID (M#1, M#2...).`,

            'echo': `MODE: ECHO/DISPLAY (SW:010)
1. **ENTER MODE**: SW[7:5]=010 -> Press S0.
2. **OUTPUT**: Terminal shows both slots:
   M#1:
   [Slot0 matrix data]
   M#2:
   [Slot1 matrix data]
3. **NOTE**: ID assigned when matrix was stored.`,

            'gen': `MODE: RANDOM GEN (SW:001)
1. **ENTER MODE**: SW[7:5]=001 -> Press S0.
2. **SETUP**: Set "DIMENSIONS" (e.g. 3x3).
3. **EXECUTE**: Click "FPGA AUTO-GEN".
   - Sends "M N 2" command.
   - Board generates 2 random matrices.
4. **VERIFY**: Use Mode 010 (Echo) to display slots.`,

            'add': `MODE: ADDITION (SW:011 -> SW:001)
1. **PREP A**: Mode 000 (SW:000) -> S0.
   - Send Matrix A (Slot0).
2. **PREP B**: Mode 000 (SW:000) -> S0.
   - Send Matrix B (Slot1).
3. **CALC MODE**: SW[7:5]=011 -> Press S0.
4. **OP SELECT**: SW[7:5]=001 (Add) -> Press S0.
5. **CONFIRM**: Press S0 again (Confirm Operands).
6. **RESULT**: Watch Terminal.`,

            'mult': `MODE: MATMUL (SW:011 -> SW:011)
1. **PREP**: Load A (MxN) then B (NxP).
   - Tip: Press S1 (Reset) if unsure of slots.
2. **CALC MODE**: SW[7:5]=011 -> Press S0.
3. **OP SELECT**: SW[7:5]=011 (MatMul) -> S0.
4. **EXECUTE**: Press S0.
5. **RESULT**: Watch Terminal.`,

            'scalar': `MODE: SCALAR (SW:011 -> SW:010)
1. **PREP**: Load Matrix A (Slot0).
2. **CALC MODE**: SW[7:5]=011 -> Press S0.
3. **OP SELECT**: SW[7:5]=010 (Scalar) -> S0.
4. **CONFIRM**: Press S0.
5. **INPUT**: Type value (e.g. 5) in "Raw CMD" -> Click TX.`,

            'trans': `MODE: TRANSPOSE (SW:011 -> SW:000)
1. **PREP**: Load Matrix A (Slot0).
2. **CALC MODE**: SW[7:5]=011 -> Press S0.
3. **OP SELECT**: SW[7:5]=000 (Trans) -> S0.
4. **EXECUTE**: Press S0.
5. **RESULT**: Watch Terminal.`,

            'conv': `MODE: CONVOLUTION (SW:011 -> SW:100)
1. **PREP A**: Reset (S1) -> Mode 000 -> S0.
   - Send Dummy Matrix A (Slot0).
2. **PREP B**: Mode 000 -> S0.
   - Send Kernel B (3x3) (Slot1).
3. **CALC MODE**: SW[7:5]=011 -> Press S0.
4. **OP SELECT**: SW[7:5]=100 (Conv) -> S0.
5. **EXECUTE**: Press S0 -> Wait for Output.
   - Output: 80 values (8x10).`
        };

        let text = hints[op] || 'Select an operation to see instructions.';
        text = text.trim();
        text = text.replace(/^\s+/gm, '');
        text = text.replace(/\*\*(.*?)\*\*/g, '<b>$1</b>');
        hintEl.innerHTML = text;
    }
};

const MatrixMath = {
    add: (A, B) => A.data.map((v, i) => v + (B.data[i] || 0)),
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
    scalar: (A, B) => {
        const s = B.data[0];
        return A.data.map(v => v * s);
    },
    transpose: (A) => {
        let C = new Array(A.m * A.n).fill(0);
        for (let r = 0; r < A.m; r++) {
            for (let c = 0; c < A.n; c++) {
                C[c * A.m + r] = A.data[r * A.n + c];
            }
        }
        return C;
    },
    conv: (Img, Ker) => {
        // Built-in 10x12 Image logic for simulation
        // Expected output size 8x10 (80 elements)
        // If needed for verify we could implement full conv logic or
        // fallback to just checking lengths.
        // For now, let's assume if size is 80 it's likely correct format.
        // But better to return null and rely on hardware check unless we mock image.
        return null;
    }
};

const VerificationManager = {
    inputs: [],
    lastCalc: null,
    resultBuffer: [],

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

        if (!this.resultBuffer) this.resultBuffer = [];
        this.resultBuffer.push(...rowNums);

        const inputs = this.inputs;
        if (inputs.length === 0) return;

        let expected = null;
        let B = inputs[inputs.length - 1];
        let A = inputs.length > 1 ? inputs[inputs.length - 2] : null;

        try {
            switch (op) {
                case 'add': if (A && B) expected = MatrixMath.add(A, B); break;
                case 'mult': if (A && B) expected = MatrixMath.mult(A, B); break;
                case 'scalar': if (A && B) expected = MatrixMath.scalar(A, B); break;
                case 'trans': if (B) { expected = MatrixMath.transpose(B); A = B; B = null; } break;
            }
        } catch (e) { console.error(e); }

        if (!expected) return;

        if (this.resultBuffer.length < expected.length) {
            this.updateStatus(`RECEIVING... (${this.resultBuffer.length}/${expected.length})`);
            return;
        }

        const received = this.resultBuffer.slice(0, expected.length);
        const isMatch = JSON.stringify(received) === JSON.stringify(expected);

        this.lastCalc = { op, A, B, expected, received, match: isMatch };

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
