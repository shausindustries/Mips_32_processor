`timescale 1ns / 1ps

module tb_top;

    // -------------------------------------------------------------------------
    // Simulation Parameters
    // -------------------------------------------------------------------------
    localparam integer CLK_PERIOD = 10;   // 100 MHz clock (10 ns)
    localparam integer SIM_CYCLES = 200;  // Number of clock cycles to run

    // -------------------------------------------------------------------------
    // DUT Top-Level Signals
    // -------------------------------------------------------------------------
    reg         clk;
    reg         rst;
    wire [31:0] mem_addr;
    wire [31:0] mem_data;
    wire        mem_w;
    wire        cm;
    wire [31:0] mem_rd;

    // -------------------------------------------------------------------------
    // Instantiate DUT
    // -------------------------------------------------------------------------
    top dut (
        .clk      (clk),
        .rst      (rst),
        .mem_addr (mem_addr),
        .mem_data (mem_data),
        .mem_w    (mem_w),
        .cm       (cm),
        .mem_rd   (mem_rd)
    );

    // -------------------------------------------------------------------------
    // Clock Generation
    // -------------------------------------------------------------------------
    initial clk = 1'b0;
    always #(CLK_PERIOD / 2) clk = ~clk;

    // -------------------------------------------------------------------------
    // Reset Bypass
    // Held inactive (0) so partially implemented reset blocks do not stall
    // or corrupt state. Change to 1'b1 if your submodules use active-low reset.
    // -------------------------------------------------------------------------
    initial begin
        rst = 1'b1;
        #(CLK_PERIOD * 2);
        rst = 1'b0;
    end

    // -------------------------------------------------------------------------
    // Simple Backing Main Memory (services dm_cache misses & writebacks)
    // Assumes byte-addressed mem_addr (uses mem_addr[11:2]).
    // If dm_cache outputs word addresses, change mem_addr[11:2] to mem_addr[9:0].
    // -------------------------------------------------------------------------
    reg [31:0] main_mem [0:1023];
    integer i;

    initial begin
        for (i = 0; i < 1024; i = i + 1) begin
            main_mem[i] = i;
        end
    end

    assign mem_rd = main_mem[mem_addr[11:2]];

    always @(posedge clk) begin
        if (mem_w) begin
            main_mem[mem_addr[11:2]] <= mem_data;
        end
    end

    // -------------------------------------------------------------------------
    // GTKWave Probe Wires (flattened from top for quick waveform inspection)
    // -------------------------------------------------------------------------
    // Fetch & Instruction Queue
    wire [31:0] w_pc            = dut.pc_op;
    wire [31:0] w_fetched_instr = dut.instr;
    wire [31:0] w_iq_pc         = dut.addr;
    wire [31:0] w_iq_instr      = dut.ins;

    // Scalar & Control Decoded Signals
    wire        w_adr           = dut.adr;
    wire        w_subr          = dut.subr;
    wire        w_mulr          = dut.mulr;
    wire        w_divr          = dut.divr;
    wire        w_ld            = dut.ld;
    wire        w_sw            = dut.sw;
    wire        w_br            = dut.br;
    wire        w_j             = dut.j;

    // Multimedia SIMD / DLP Decoded Signals
    wire        w_pack          = dut.pack;
    wire        w_pab           = dut.pab;
    wire        w_pah           = dut.pah;
    wire        w_psb           = dut.psb;
    wire        w_psh           = dut.psh;

    // Out-of-Order Issue, CDB Broadcast & ROB Commit
    wire [3:0]  w_rob_tag       = dut.tag_rob;
    wire [4:0]  w_dest_reg      = dut.fd_reg;
    wire [35:0] w_cdb           = dut.cdb;
    wire        w_commit        = dut.commit;
    wire [4:0]  w_commit_reg    = dut.rob_out[36:32];
    wire [31:0] w_commit_data   = dut.rob_out[31:0];
    wire        w_rob_empty     = dut.emp;
    wire        w_rob_full      = dut.full;
    wire        w_mispredict    = dut.mispredict;

    // Reservation Station Ready Flags
    wire        w_rdy_add       = dut.rdya;
    wire        w_rdy_ld        = dut.rdyl;
    wire        w_rdy_sw        = dut.rdys;
    wire        w_rdy_br        = dut.rdyb;
    wire        w_rdy_padd      = dut.rdypa;
    wire        w_rdy_psub      = dut.rdyps;

    // -------------------------------------------------------------------------
    // VCD Waveform Dump & Simulation Run
    // -------------------------------------------------------------------------
    initial begin
        $dumpfile("top_wave.vcd");
        $dumpvars(0, tb_top);

        repeat (SIM_CYCLES) @(posedge clk);
        $finish;
    end

endmodule
