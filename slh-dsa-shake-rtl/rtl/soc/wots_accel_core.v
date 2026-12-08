`timescale 1ns / 1ps
`include "wots_defs.vh"
// ---------------------------------------------------------------------------
// wots_accel_core — bus-neutral accelerator core.
//
//   CSR block + frame RX (ping-pong job slots) + WOTS engine + frame TX
//   + performance counters + interrupt.
//
// Test:  make -C sim system    (AXI4 top, wraps this core)
//        make -C sim avalon    (Avalon top, needs your wots_accel_avalon too)
//        make -C sim lint
// Plain Verilog-2005 only. Do not change the port list: wots_accel_axi.v,
// your wots_accel_avalon.v and sw/wots_accel.h depend on it.
//
// ===========================================================================
// 1. Register bus (driven by wots_accel_axi or wots_accel_avalon)
// ===========================================================================
//   reg_wr   : one-cycle write strobe, reg_addr / reg_wdata valid with it
//   reg_rd   : one-cycle read strobe
//   reg_addr : BYTE address (0x00, 0x04, ...); bits [1:0] are always 0
//   reg_rdata: must be valid on the cycle AFTER reg_rd and hold its value
//              until the next reg_rd (both wrappers sample it then).
//   No wait states: every access completes; you cannot stall the bus.
//
// ===========================================================================
// 2. CSR map (offsets and bit numbers are in wots_defs.vh / sw/wots_accel.h)
// ===========================================================================
//   0x00 ID          RO  `WOTS_ID_VALUE
//   0x04 VERSION     RO  [7:0] `WOTS_HW_VERSION, [15:8] NUM_LANES,
//                        [23:16] `WOTS_MODES_SUPPORTED, [31:24] 0
//   0x08 CTRL        WO  bit0 START, bit1 SOFT_RESET (both self-clearing;
//                        reads return 0)
//   0x0C STATUS      RW  [0] RUNNING  [1] DONE  [2] ERROR  [3] ENG_BUSY
//                        [4] RX_ACTIVE  [15:5] 0  [31:16] jobs sent so far
//                        Write 1 to bit1 clears DONE; write 1 to bit2 clears
//                        ERROR and ERROR_CODE. Other bits ignore writes.
//   0x10 JOB_COUNT   RW  [15:0] jobs per batch. Reset value 1.
//   0x14 MODE        RW  [1:0] 0 PKGEN, 1 SIGN, 2 PK_FROM_SIG.
//                        Reset value `WOTS_MODE_PK_FROM_SIG.
//   0x18 IRQ_EN      RW  [0] DONE, [1] ERROR
//   0x1C ERROR_CODE  RO  sticky bits `WOTS_ERR_* (see section 4)
//   0x20..0x3C       RO  performance counters (section 5)
//   Unmapped offsets read 0 and ignore writes.
//
// ===========================================================================
// 3. Batch control behaviour
// ===========================================================================
//   - JOB_COUNT and MODE writes are IGNORED while RUNNING (software must not
//     change the batch underneath the datapath).
//   - START while RUNNING is ignored.
//   - START while idle:
//       MODE == 3           -> do not run; set ERROR and ERR_BAD_MODE
//       JOB_COUNT == 0      -> do not run; set ERROR and ERR_ZERO_JOBS
//       otherwise           -> RUNNING = 1, clear DONE, ERROR, ERROR_CODE,
//                              clear the perf counters, and give RX and TX
//                              a ONE-CYCLE start pulse (they latch
//                              job_count / mode on it).
//   - The batch is finished when frame TX reports all_sent. Then
//     RUNNING = 0 and DONE = 1.
//     Careful: all_sent may still be high from the PREVIOUS batch in the
//     cycles around a new start. Think about which cycle you may first
//     trust it.
//   - SOFT_RESET resets RX, engine and TX (their rst_n) for one cycle and
//     ends RUNNING. Decide and document what it does to DONE / ERROR / CSRs.
//   - irq is LEVEL: high while (DONE and IRQ_EN[0]) or (ERROR and IRQ_EN[1]).
//     It must drop once software clears the status bit.
//
// ===========================================================================
// 4. Errors (ERROR_CODE bits, sticky until START or STATUS write-1-to-clear)
// ===========================================================================
//   ERR_BAD_MODE, ERR_ZERO_JOBS : from START (section 3)
//   ERR_RX_EARLY_LAST           : frame RX err_early_last pulse while RUNNING
//   ERR_RX_NO_LAST              : frame RX err_no_last pulse while RUNNING
//   ERR_ENGINE                  : engine error while RUNNING
//   Any of these also sets STATUS.ERROR.
//
// ===========================================================================
// 5. Performance counters (32-bit, cleared by an accepted START, counting
//    only while RUNNING)
// ===========================================================================
//   0x20 CYC_TOTAL   every cycle
//   0x24 CYC_ENGINE  cycles engine busy is high
//   0x28 HASH_COUNT  + number of lanes with perf_hash_fire set this cycle
//   0x2C SVC_BUSY    + number of lanes with perf_svc_busy set this cycle
//   0x30 WAIT_SLOT   cycles engine perf_wait_slot is high
//   0x34 RX_STALL    cycles the input stream has s_valid && !s_ready
//   0x38 TX_STALL    cycles the output stream has m_valid && !m_ready
//   0x3C JOBS_DONE   frame TX jobs_sent (same as STATUS[31:16])
//   NUM_LANES is 1..15, so the per-cycle lane counts fit in 4 bits.
//
// ===========================================================================
// 6. Submodules you must instantiate (ports listed; read their headers)
// ===========================================================================
//   wots_frame_rx  (rtl/soc/wots_frame_rx.v)
//     in : clk, rst_n, start, job_count[15:0], mode[1:0],
//          s_valid, s_data[31:0], s_last,
//          slot_rd_en, slot_rd_addr[5:0], slot_release
//     out: s_ready, slot_valid, slot_rd_data[127:0],
//          err_early_last, err_no_last, active
//   wots_engine #(.NUM_LANES)  (rtl/wots/wots_engine.v)
//     in : clk, rst_n, mode[1:0], slot_valid, slot_rd_data[127:0], out_ready
//     out: slot_rd_en, slot_rd_addr[5:0], slot_release,
//          out_valid, out_data[127:0], out_last, busy, error,
//          perf_hash_fire[NUM_LANES-1:0], perf_svc_busy[NUM_LANES-1:0],
//          perf_wait_slot
//   wots_frame_tx  (rtl/soc/wots_frame_tx.v)
//     in : clk, rst_n, start, job_count[15:0],
//          out_valid, out_data[127:0], out_last, m_ready
//     out: out_ready, m_valid, m_data[31:0], m_last,
//          all_sent, jobs_sent[15:0]
//   Stream ports s_* / m_* of this core connect straight to RX / TX.
//
// ===========================================================================
// 7. What the testbenches check — and what they do NOT
// ===========================================================================
//   Checked (tb_wots_accel_axi.v / tb_wots_accel_avalon.v):
//     ID value; MODE = 3 + START leaves RUNNING = 0 and sets ERROR;
//     per mode: all output words correct, IRQ rises, STATUS has DONE = 1,
//     ERROR = 0, [31:16] = job count; writing 0x2 to STATUS drops irq.
//   NOT checked (you are responsible; consider adding tests):
//     SOFT_RESET, ERR_ZERO_JOBS, the RX/engine error bits, writes ignored
//     while RUNNING, START while RUNNING, counter values, reg_rdata holding
//     between reads.
//
// (only open it after you have tried; diff against it as a last resort).
// ---------------------------------------------------------------------------
module wots_accel_core #(
    parameter NUM_LANES = 2
)(
    input  wire        clk,
    input  wire        rst_n,

    input  wire        reg_wr,
    input  wire        reg_rd,
    input  wire [7:0]  reg_addr,
    input  wire [31:0] reg_wdata,
    output reg  [31:0] reg_rdata,

    input  wire        s_valid,
    output wire        s_ready,
    input  wire [31:0] s_data,
    input  wire        s_last,

    output wire        m_valid,
    input  wire        m_ready,
    output wire [31:0] m_data,
    output wire        m_last,

    output wire        irq
);

    // Batch configuration
    reg  [1:0]  mode_q;
    reg  [15:0] job_count;
    reg  [1:0]  irq_en;

    // Batch control and status
    reg        start_req;
    reg        soft_reset;
    reg        running;
    reg        done;
    reg        error_st;
    reg  [7:0] error_code;
    wire       mode_ok = (mode_q != 2'd3);
    wire       start_ok = start_req && !running && (job_count != 16'd0) && mode_ok;
    wire       reset_active_n = rst_n && !soft_reset;

    // Slot interface between Frame RX and WOTS Engine
    wire         slot_valid;
    wire         slot_rd_en;
    wire [5:0]   slot_rd_addr;
    wire [127:0] slot_rd_data;
    wire         slot_release;

    // Result interface between WOTS Engine and Frame TX
    wire         out_valid;
    wire         out_ready;
    wire [127:0] out_data;
    wire         out_last;

    // Submodule status and errors
    wire        rx_active;
    wire        rx_err_early_last;
    wire        rx_err_no_last;
    wire        eng_busy;
    wire        eng_error;
    wire        tx_all_sent;
    wire [15:0] tx_jobs_sent;

    // Performance events
    wire [NUM_LANES-1:0] perf_hash_fire;
    wire [NUM_LANES-1:0] perf_svc_busy;
    wire                 perf_wait_slot;

    // Batch performance counters
    reg [31:0] cycle_total;
    reg [31:0] cycle_engine;
    reg [31:0] hash_count;
    reg [31:0] svc_busy;
    reg [31:0] wait_slot_cycle;
    reg [31:0] rx_stall_cycle;
    reg [31:0] tx_stall_cycle;

    // Per-cycle lane counts
    reg [5:0] hash_fire_count;
    reg [5:0] svc_count;
    integer index;

    assign irq = (irq_en[0] && done) || (irq_en[1] && error_st);

    // Registered CSR readback
    always @(posedge clk) begin
        if (!rst_n) begin
            reg_rdata <= 32'd0;
        end else begin
            if (reg_rd) begin
                case (reg_addr)
                    `WOTS_CSR_ID: reg_rdata <= `WOTS_ID_VALUE;
                    `WOTS_CSR_VERSION: reg_rdata <= {8'd0, `WOTS_MODES_SUPPORTED, NUM_LANES[7:0], `WOTS_HW_VERSION};
                    `WOTS_CSR_CTRL: reg_rdata <= 32'd0;
                    `WOTS_CSR_STATUS: reg_rdata <= {tx_jobs_sent, 11'd0, rx_active, eng_busy, error_st, done, running};
                    `WOTS_CSR_JOB_COUNT: reg_rdata <= {16'd0, job_count};
                    `WOTS_CSR_MODE: reg_rdata <= {30'd0, mode_q};
                    `WOTS_CSR_IRQ_EN: reg_rdata <= {30'd0, irq_en};
                    `WOTS_CSR_ERROR_CODE: reg_rdata <= {24'd0, error_code};
                    `WOTS_CSR_CYC_TOTAL: reg_rdata <= cycle_total;
                    `WOTS_CSR_CYC_ENGINE: reg_rdata <= cycle_engine;
                    `WOTS_CSR_HASH_COUNT: reg_rdata <= hash_count;
                    `WOTS_CSR_SVC_BUSY: reg_rdata <= svc_busy;
                    `WOTS_CSR_RX_STALL: reg_rdata <= rx_stall_cycle;
                    `WOTS_CSR_TX_STALL: reg_rdata <= tx_stall_cycle;
                    `WOTS_CSR_JOBS_DONE: reg_rdata <= tx_jobs_sent;
                    default: reg_rdata <= 32'd0;
                endcase
            end
        end
    end
    // Datapath

    wots_frame_rx u_rx (
        .clk(clk),
        .rst_n(reset_active_n),

        .start(start_ok),
        .job_count(job_count),
        .mode(mode_q),

        .s_valid(s_valid),
        .s_ready(s_ready),
        .s_data(s_data),
        .s_last(s_last),

        .slot_valid(slot_valid),
        .slot_rd_en(slot_rd_en),
        .slot_rd_addr(slot_rd_addr),
        .slot_rd_data(slot_rd_data),
        .slot_release(slot_release),

        .err_early_last(rx_err_early_last),
        .err_no_last(rx_err_no_last),
        .active(rx_active)
    );

    wots_engine #(.NUM_LANES(NUM_LANES)) u_engine (
        .clk(clk),
        .rst_n(reset_active_n),
        .mode(mode_q),

        .slot_valid(slot_valid),
        .slot_rd_en(slot_rd_en),
        .slot_rd_addr(slot_rd_addr),
        .slot_rd_data(slot_rd_data),
        .slot_release(slot_release),

        .out_valid(out_valid),
        .out_ready(out_ready),
        .out_data(out_data),
        .out_last(out_last),

        .busy(eng_busy),
        .error(eng_error),
        .perf_hash_fire(perf_hash_fire),
        .perf_svc_busy(perf_svc_busy),
        .perf_wait_slot(perf_wait_slot)
    );

    wots_frame_tx u_tx (
        .clk(clk),
        .rst_n(reset_active_n),

        .start(start_ok),
        .job_count(job_count),

        .out_valid(out_valid),
        .out_ready(out_ready),
        .out_data(out_data),
        .out_last(out_last),

        .m_valid(m_valid),
        .m_ready(m_ready),
        .m_data(m_data),
        .m_last(m_last),

        .all_sent(tx_all_sent),
        .jobs_sent(tx_jobs_sent)
    );

    // Count performance events across lanes
    always @(*) begin
        hash_fire_count = 5'b0;
        svc_count = 5'b0;
        for (index = 0; index < NUM_LANES; index = index + 1) begin
            hash_fire_count = hash_fire_count + perf_hash_fire[index];
            svc_count = svc_count + perf_svc_busy[index];
        end
    end

    // Batch control, status updates and CSR writes
    always @(posedge clk) begin
        if (!rst_n) begin
            error_st <= 1'b0;
            error_code <= 8'd0;
            running <= 1'b0;
            done <= 1'b0;
            start_req <= 1'b0;
            mode_q <= `WOTS_MODE_PK_FROM_SIG;
            job_count <= 16'd1;
            soft_reset <= 1'b0;
            irq_en <= 2'b0;
            cycle_total <= 32'd0;
            cycle_engine <= 32'd0;
            hash_count <= 32'd0;
            svc_busy <= 32'd0;
            wait_slot_cycle <= 32'd0;
            rx_stall_cycle <= 32'd0;
            tx_stall_cycle <= 32'd0;
        end else if (soft_reset) begin
            running <= 1'b0;
            start_req <= 1'b0;
            error_st <= 1'b0;
            error_code <= 8'd0;
            done <= 1'b0;
            soft_reset <= 1'b0;
        end else begin
            if (!running) begin
                if (start_req && mode_q == 2'd3) begin
                    error_code[`WOTS_ERR_BAD_MODE] <= 1'b1;
                    error_st <= 1'b1;
                    start_req <= 1'b0;
                end
                if (start_req && job_count == 16'd0) begin
                    error_code[`WOTS_ERR_ZERO_JOBS] <= 1'b1;
                    error_st <= 1'b1;
                    start_req <= 1'b0;
                end

                if (start_ok) begin
                    running <= 1'b1;
                    error_st <= 1'b0;
                    start_req <= 1'b0;
                    error_code <= 8'd0;
                    done <= 1'b0;
                    cycle_total <= 32'd0;
                    cycle_engine <= 32'd0;
                    hash_count <= 32'd0;
                    svc_busy <= 32'd0;
                    wait_slot_cycle <= 32'd0;
                    rx_stall_cycle <= 32'd0;
                    tx_stall_cycle <= 32'd0;
                end
            end else begin
                if (tx_all_sent) begin
                    running <= 1'b0;
                    done <= 1'b1;
                end

                if (rx_err_early_last) begin
                    error_code[`WOTS_ERR_RX_EARLY_LAST] <= rx_err_early_last;
                    error_st <= 1'b1;
                end
                if (rx_err_no_last) begin
                    error_code[`WOTS_ERR_RX_NO_LAST] <= rx_err_no_last;
                    error_st <= 1'b1;
                end
                if (eng_error) begin
                    error_code[`WOTS_ERR_ENGINE] <= eng_error;
                    error_st <= 1'b1;
                end

                cycle_total <= cycle_total + 1'b1;
                hash_count <= hash_count + hash_fire_count;
                svc_busy <= svc_busy + svc_count;

                if (eng_busy) cycle_engine <= cycle_engine + 1'b1;
                if (perf_wait_slot) wait_slot_cycle <= wait_slot_cycle + 1'b1;
                if (s_valid && !s_ready) rx_stall_cycle <= rx_stall_cycle + 1'b1;
                if (m_valid && !m_ready) tx_stall_cycle <= tx_stall_cycle + 1'b1;
            end

            if (reg_wr) begin
                case (reg_addr)
                    `WOTS_CSR_CTRL: begin
                        if (reg_wdata[1]) soft_reset <= 1'b1;
                        else if (reg_wdata[0] && !running && !start_ok) start_req <= 1'b1;
                    end
                    `WOTS_CSR_STATUS: begin
                        if (reg_wdata[1] && !(running && tx_all_sent)) done <= 1'b0;
                        if (reg_wdata[2]
                            && !(running && (rx_err_early_last || rx_err_no_last || eng_error))
                            && !(start_req && ((mode_q == 2'd3) || (job_count == 16'd0)))) begin
                            error_st <= 1'b0;
                            error_code <= 8'd0;
                        end
                    end
                    `WOTS_CSR_JOB_COUNT: begin
                        if (!start_ok && !running) job_count <= reg_wdata[15:0];
                    end
                    `WOTS_CSR_MODE: begin
                        if (!start_ok && !running) mode_q <= reg_wdata[1:0];
                    end
                    `WOTS_CSR_IRQ_EN: begin
                        irq_en <= reg_wdata[1:0];
                    end
                endcase
            end
        end
    end

endmodule
