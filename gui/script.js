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
        // Accumulate data and split by newlines
        this.inputBuffer += data;

        // Process complete lines
        let lines = this.inputBuffer.split(/\r?\n/);

        // Keep the incomplete part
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

const UIManager = {
    serial: new SerialManager(),

    init() {
        // Event Listeners
        document.getElementById('connect-btn').addEventListener('click', () => this.toggleConnection());
        document.getElementById('gen-grid-btn').addEventListener('click', () => this.generateInputGrid());
        document.getElementById('rand-grid-btn').addEventListener('click', () => this.randomFillGrid());
        document.getElementById('send-btn').addEventListener('click', () => this.sendMatrix());
        document.getElementById('clear-btn').addEventListener('click', () => this.generateInputGrid()); // Reset grid
        document.getElementById('clear-log-btn').addEventListener('click', () => this.clearLog());

        // Help & Hints
        document.getElementById('op-select').addEventListener('change', () => {
            VerificationManager.reset();
            HelpManager.updateHint();
        });
        document.getElementById('help-btn').addEventListener('click', () => HelpManager.toggleModal());
        document.querySelector('.close-modal').addEventListener('click', () => HelpManager.toggleModal());

        // Hint Toggle
        document.querySelector('.hint-header').addEventListener('click', () => HelpManager.toggleHint());

        // Quick Commands
        document.querySelectorAll('.cmd-chip').forEach(btn => {
            btn.addEventListener('click', (e) => this.sendQuickCommand(e.target.dataset.cmd));
        });

        this.generateInputGrid(); // Initial Grid
        HelpManager.updateHint();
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
        const inputs = document.querySelectorAll('.matrix-cell');
        inputs.forEach(input => {
            // Random integer between -9 and 99
            input.value = Math.floor(Math.random() * 50) - 10;
        });
    },

    async sendMatrix() {
        if (!this.serial.isConnected) {
            alert('SYSTEM OFFLINE: PLEASE CONNECT DEVICE');
            return;
        }

        const inputs = document.querySelectorAll('.matrix-cell');
        const m = parseInt(document.getElementById('dim-m').value);
        const n = parseInt(document.getElementById('dim-n').value);

        let matrixData = [];
        let dataStr = '';

        inputs.forEach(input => {
            const val = parseInt(input.value) || 0;
            matrixData.push(val);
        });

        // Store for verification
        VerificationManager.addInput({ m, n, data: matrixData });

        // Protocol Fix: Send Dimensions First!
        // M [space] N [space] Data...
        dataStr = `${m} ${n} `;
        matrixData.forEach(val => {
            dataStr += val + ' ';
        });

        // Send with newline
        dataStr += '\r\n';

        this.log(`TX: [DIM] ${m}x${n} [DATA] ${inputs.length} ITEMS`, 'tx');
        await this.serial.send(dataStr);
    },

    async sendQuickCommand(cmd) {
        if (!this.serial.isConnected) return;

        // Try to parse quick commands for verification too if possible
        if (cmd.includes("1 1 1")) { // Ones Kernel
            VerificationManager.addInput({ m: 3, n: 3, data: Array(9).fill(1) });
        }

        this.log(`TX: ${cmd}`, 'tx');
        await this.serial.send(cmd + '\r\n');
    },

    log(msg, type) {
        const term = document.getElementById('terminal-output');

        // Create generic line div
        const isMatrixRow = /^[\d\-\s]+$/.test(msg.trim()) && msg.trim().split(/\s+/).length > 2;

        const div = document.createElement('div');
        div.className = `log-line ${type}`;

        if (isMatrixRow && type === 'rx') {
            div.className += ' matrix-row';
            const nums = msg.trim().split(/\s+/).map(Number);

            // Render Cells
            nums.forEach(num => {
                const cell = document.createElement('span');
                cell.className = 'matrix-cell';
                cell.textContent = num;
                div.appendChild(cell);
            });

            // Trigger Verification
            VerificationManager.checkResult(nums);

        } else {
            div.textContent = msg;
        }

        term.appendChild(div);
        term.scrollTop = term.scrollHeight; // Auto scroll
    },

    clearLog() {
        document.getElementById('terminal-output').innerHTML = '<div class="log-line system">LOG CLEARED</div>';
        VerificationManager.reset();
    }
};

const HelpManager = {
    toggleModal() {
        const el = document.getElementById('help-modal');
        el.classList.toggle('hidden');
    },

    toggleHint() {
        // Toggle the 'collapsed' class on the container
        const container = document.querySelector('.hint-container');
        container.classList.toggle('collapsed');
        // Button rotation is handled by CSS based on container class
    },

    updateHint() {
        const op = document.getElementById('op-select').value;
        const hintEl = document.getElementById('smart-hint-text');

        const hints = {
            'add': 'MODE: ADDITION (SW:001)\n1. Set Switches SW[7:5] = 001\n2. Press S0 (Confirm Mode)\n3. Config Matrix A (MxN) -> Click [TRANSMIT DATA]\n4. **Press S0** (Confirm Matrix A Input)\n5. Config Matrix B (MxN) -> Click [TRANSMIT DATA]\n6. **Press S0** (Start Calculation)\n7. Result will appear in DATA STREAM',

            'sub': 'MODE: SUBTRACTION (SW:???)\n1. Set Switches for SUB\n2. Press S0 (Confirm Mode)\n3. Transmit Matrix A\n4. **Press S0** (Confirm A)\n5. Transmit Matrix B\n6. **Press S0** (Start Calculation)\n7. Check Result in DATA STREAM',

            'mult': 'MODE: MULTIPLICATION (SW:011)\n1. Set SW[7:5] = 011\n2. Press S0 (Confirm Mode)\n3. Transmit Matrix A (MxN)\n4. **Press S0** (Confirm A)\n5. Transmit Matrix B (NxP)\n   (Ensure Cols A == Rows B)\n6. **Press S0** (Start Calculation)',

            'scalar': 'MODE: SCALAR MULT (SW:010)\n1. Set SW[7:5] = 010\n2. Press S0 (Confirm Mode)\n3. Transmit Matrix A\n4. **Press S0** (Confirm A)\n5. Set Scalar Value on SW[3:0]\n6. **Press S0** (Confirm Scalar & Calc)',

            'trans': 'MODE: TRANSPOSE (SW:000)\n1. Set SW[7:5] = 000\n2. Press S0 (Confirm Mode)\n3. Transmit Matrix A\n4. **Press S0** (Start Calculation)',

            'conv': 'MODE: CONVOLUTION (SW:100)\n1. Set SW[7:5] = 100\n2. Press S0 (Confirm Mode)\n3. Transmit Image Matrix\n4. **Press S0** (Confirm Image)\n5. Transmit Kernel Matrix\n6. **Press S0** (Start Calculation)'
        };

        hintEl.textContent = hints[op] || 'Select an operation to see instructions.';
    }
};

const MatrixMath = {
    add: (A, B) => A.data.map((v, i) => v + (B.data[i] || 0)),
    sub: (A, B) => A.data.map((v, i) => v - (B.data[i] || 0)),
    mult: (A, B) => {
        // Simple matrix mult A(mxn) * B(nxp)
        // If dimensions don't match, return null or error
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
        // Assume Matrix B's first element is the scalar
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
        // 2D Convolution (Valid)
        // Output dim = (Img.m - Ker.m + 1) x (Img.n - Ker.n + 1)
        let m = Img.m - Ker.m + 1;
        let n = Img.n - Ker.n + 1;
        if (m <= 0 || n <= 0) return null;

        let C = new Array(m * n).fill(0);
        for (let r = 0; r < m; r++) {
            for (let c = 0; c < n; c++) {
                let sum = 0;
                for (let kr = 0; kr < Ker.m; kr++) {
                    for (let kc = 0; kc < Ker.n; kc++) {
                        sum += Img.data[(r + kr) * Img.n + (c + kc)] * Ker.data[kr * Ker.n + kc];
                    }
                }
                C[r * n + c] = sum;
            }
        }
        return C;
    }
};

const VerificationManager = {
    inputs: [], // Stack of sent matrices {m, n, data}

    reset() {
        this.inputs = [];
        this.updateStatus('PENDING');
    },

    addInput(matrix) {
        this.inputs.push(matrix);
        // Keep only last 2 usually (Op A, B)
        if (this.inputs.length > 2) this.inputs.shift();
    },

    updateStatus(status, isMatch) {
        const el = document.getElementById('verify-status');
        el.textContent = status;
        if (status === 'PENDING') {
            el.className = 'value-text';
        } else if (isMatch) {
            el.className = 'value-text success';
            el.style.color = '#00ff00';
            el.style.textShadow = '0 0 10px #00ff00';
        } else {
            el.className = 'value-text error';
            el.style.color = '#ff0000';
            el.style.textShadow = '0 0 10px #ff0000';
        }
    },

    checkResult(receivedData) {
        const op = document.getElementById('op-select').value;
        const inputs = this.inputs;
        if (inputs.length === 0) return;

        let expected = null;
        let B = inputs[inputs.length - 1];
        let A = inputs.length > 1 ? inputs[inputs.length - 2] : null; // Older input

        try {
            switch (op) {
                case 'add':
                    if (A && B) expected = MatrixMath.add(A, B);
                    break;
                case 'sub':
                    if (A && B) expected = MatrixMath.sub(A, B);
                    break;
                case 'mult':
                    if (A && B) expected = MatrixMath.mult(A, B);
                    break;
                case 'scalar':
                    if (A && B) expected = MatrixMath.scalar(A, B);
                    break;
                case 'trans':
                    if (B) expected = MatrixMath.transpose(B); // Transpose only needs 1 input
                    break;
                case 'conv':
                    // A=Image, B=Kernel Usually. 
                    if (A && B) expected = MatrixMath.conv(A, B);
                    break;
            }
        } catch (e) { console.error(e); }

        if (!expected) {
            // Could calculate expected yet
            return;
        }

        // Check if receivedData matches ANY part of expected result or loosely matches
        const isSubset = this.isArraySubset(receivedData, expected);
        if (isSubset) {
            this.updateStatus('MATCH CONFIRMED', true);
        } else {
            this.updateStatus('MISMATCH', false);
            console.log('Expected:', expected);
            console.log('Received:', receivedData);
        }
    },

    isArraySubset(sub, main) {
        // Checks if 'sub' array appears as a contiguous sequence in 'main'
        if (sub.length > main.length) return false;
        // Naive search
        for (let i = 0; i <= main.length - sub.length; i++) {
            let match = true;
            for (let j = 0; j < sub.length; j++) {
                if (main[i + j] !== sub[j]) { match = false; break; }
            }
            if (match) return true;
        }
        return false;
    }
};

class ThemeManager {
    constructor() {
        this.select = document.getElementById('theme-select');
        this.select.addEventListener('change', (e) => this.setTheme(e.target.value));
        // Init default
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
        console.log('Background Effect Initializing...');
        this.canvas = document.getElementById('bg-canvas');
        if (!this.canvas) {
            console.error('Cannot find canvas element #bg-canvas');
            return;
        }
        this.ctx = this.canvas.getContext('2d');
        this.resize();
        window.addEventListener('resize', () => this.resize());

        // Mouse Interaction
        window.addEventListener('mousemove', (e) => {
            this.mouse.x = e.x;
            this.mouse.y = e.y;
        });
        window.addEventListener('mouseleave', () => {
            this.mouse.x = null;
            this.mouse.y = null;
        });

        this.createParticles();
        this.animate();
    },

    setTheme(theme) {
        this.theme = theme;
        if (this.canvas) { // Safety check
            this.createParticles();
        }
    },

    resize() {
        if (!this.canvas) return;
        this.canvas.width = window.innerWidth;
        this.canvas.height = window.innerHeight;
    },

    createParticles() {
        if (!this.canvas) return; // Safety check for null canvas

        this.particles = [];
        const count = 100; // Particle Density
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
        if (!this.canvas || !this.ctx) return; // Safety check

        this.ctx.clearRect(0, 0, this.canvas.width, this.canvas.height);

        let colorBase = '0, 243, 255'; // Cyberpunk cyan (RGB)
        if (this.theme === 'matrix') colorBase = '0, 255, 0';
        if (this.theme === 'scifi-light') colorBase = '255, 136, 0';

        // Draw Mouse Glow
        if (this.mouse.x != null) {
            const glow = this.ctx.createRadialGradient(
                this.mouse.x, this.mouse.y, 1,
                this.mouse.x, this.mouse.y, this.mouse.radius
            );
            glow.addColorStop(0, `rgba(${colorBase}, 0.2)`);
            glow.addColorStop(1, `rgba(${colorBase}, 0)`);
            this.ctx.fillStyle = glow;
            this.ctx.beginPath();
            this.ctx.arc(this.mouse.x, this.mouse.y, this.mouse.radius, 0, Math.PI * 2);
            this.ctx.fill();
        }

        // Update and Draw Particles
        for (let i = 0; i < this.particles.length; i++) {
            let p = this.particles[i];

            p.x += p.speedX;
            p.y += p.speedY;

            // Bounce off edges
            if (p.x < 0 || p.x > this.canvas.width) p.speedX *= -1;
            if (p.y < 0 || p.y > this.canvas.height) p.speedY *= -1;

            // Interaction with Mouse
            if (this.mouse.x != null) {
                let dx = this.mouse.x - p.x;
                let dy = this.mouse.y - p.y;
                let distance = Math.sqrt(dx * dx + dy * dy);
                if (distance < this.mouse.radius) {
                    const forceDirectionX = dx / distance;
                    const forceDirectionY = dy / distance;
                    const force = (this.mouse.radius - distance) / this.mouse.radius;
                    // Repel force
                    const directionX = forceDirectionX * force * p.density;
                    const directionY = forceDirectionY * force * p.density;

                    p.x -= directionX * 0.5;
                    p.y -= directionY * 0.5;
                }
            }

            // Draw Particle
            this.ctx.fillStyle = `rgba(${colorBase}, 0.8)`;
            this.ctx.beginPath();
            this.ctx.arc(p.x, p.y, p.size, 0, Math.PI * 2);
            this.ctx.fill();

            // Connect Lines
            for (let j = i; j < this.particles.length; j++) {
                let p2 = this.particles[j];
                let dx = p.x - p2.x;
                let dy = p.y - p2.y;
                let distance = Math.sqrt(dx * dx + dy * dy);

                if (distance < 100) {
                    this.ctx.beginPath();
                    this.ctx.strokeStyle = `rgba(${colorBase}, ${1 - distance / 100})`;
                    this.ctx.lineWidth = 1;
                    this.ctx.moveTo(p.x, p.y);
                    this.ctx.lineTo(p2.x, p2.y);
                    this.ctx.stroke();
                }
            }
        }
        requestAnimationFrame(() => this.animate());
    }
};

// Start
window.addEventListener('load', () => {
    // FIX: Initialize BackgroundEffect FIRST so canvas context is ready
    BackgroundEffect.init();

    UIManager.init();

    // ThemeManager calls BackgroundEffect.setTheme(), so BackgroundEffect must be ready
    new ThemeManager();
});
