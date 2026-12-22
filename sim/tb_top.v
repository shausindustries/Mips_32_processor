`timescale 1ns / 1ps

module tb_top;

    localparam integer CLK_PERIOD = 10;
    localparam integer SIM_CYCLES = 80;

    reg         clk;
    reg         rst;
    wire [31:0] mem_addr;
    wire [31:0] mem_data;
    wire        mem_w;
    wire        cm;
    wire [31:0] mem_rd;

    top dut (
        .clk      (clk),
        .rst      (rst),
        .mem_addr (mem_addr),
        .mem_data (mem_data),
        .mem_w    (mem_w),
        .cm       (cm),
        .mem_rd   (mem_rd)
    );

    initial clk = 1'b0;
    always #(CLK_PERIOD / 2) clk = ~clk;

    initial begin
        rst = 1'b1;
        #25;
        rst = 1'b0;
    end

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

    // GTKWave probe wires
    wire [31:0] w_pc            = dut.pc_op;
    wire [31:0] w_fetched_instr = dut.instr;
    wire [31:0] w_iq_pc         = dut.addr;
    wire [31:0] w_iq_instr      = dut.ins;

    wire        w_adr           = dut.adr;
    wire        w_subr          = dut.subr;
    wire        w_mulr          = dut.mulr;
    wire        w_divr          = dut.divr;
    wire        w_ld            = dut.ld;
    wire        w_sw            = dut.sw;
    wire        w_br            = dut.br;
    wire        w_j             = dut.j;

    wire        w_pack          = dut.pack;
    wire        w_pab           = dut.pab;
    wire        w_pah           = dut.pah;
    wire        w_psb           = dut.psb;
    wire        w_psh           = dut.psh;

    wire [3:0]  w_rob_tag       = dut.tag_rob;
    wire [4:0]  w_dest_reg      = dut.fd_reg;
    wire [35:0] w_cdb           = dut.cdb;
    wire        w_commit        = dut.commit;
    wire [4:0]  w_commit_reg    = dut.rob_out[36:32];
    wire [31:0] w_commit_data   = dut.rob_out[31:0];
    wire        w_rob_empty     = dut.emp;
    wire        w_rob_full      = dut.full;
    wire        w_mispredict    = dut.mispredict;

    wire        w_rdy_add       = dut.rdya;
    wire        w_rdy_ld        = dut.rdyl;
    wire        w_rdy_sw        = dut.rdys;
    wire        w_rdy_br        = dut.rdyb;
    wire        w_rdy_padd      = dut.rdypa;
    wire        w_rdy_psub      = dut.rdyps;

    // Runtime event monitors
    reg saw_mispredict;
    reg saw_mem_w;
    integer fail_count;

    initial begin
        saw_mispredict = 1'b0;
        saw_mem_w      = 1'b0;
        fail_count     = 0;
    end

    always @(posedge clk) begin
        if (!rst) begin
            if (w_mispredict === 1'b1)
                saw_mispredict <= 1'b1;
            if (mem_w === 1'b1)
                saw_mem_w <= 1'b1;
        end
    end

    task check_val;
        input [127:0] label;
        input [31:0]  actual;
        input [31:0]  expected;
        begin
            if (actual === expected) begin
                $display("[PASS] %0s = 0x%08h", label, actual);
            end
            else begin
                $display("[FAIL] %0s = 0x%08h (expected 0x%08h)", label, actual, expected);
                fail_count = fail_count + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("top_wave.vcd");
        $dumpvars(0, tb_top);

        repeat (SIM_CYCLES) @(posedge clk);

        $display("\n================ SELF-CHECKING SCOREBOARD ================");
        check_val("$8  (RAW add)",    dut.rf.mem[8],  32'h0000_000A);
        check_val("$9  (RAW add)",    dut.rf.mem[9],  32'h0000_0014);
        check_val("$10 (lw + add)",   dut.rf.mem[10], 32'h0000_0014);
        check_val("$11 (beq rs)",     dut.rf.mem[11], 32'h0000_0001);
        check_val("$12 (beq rt)",     dut.rf.mem[12], 32'h0000_0001);
        check_val("$13 (flushed)",    dut.rf.mem[13], 32'h0000_0000);
        check_val("$14 (br target)",  dut.rf.mem[14], 32'h0000_0009);
        check_val("$15 (SIMD op A)",  dut.rf.mem[15], 32'hFFFF_FF80);
        check_val("$16 (SIMD op B)",  dut.rf.mem[16], 32'h0000_0081);
        check_val("$17 (PADD.B)",     dut.rf.mem[17], 32'hFFFF_FF01);
        check_val("$18 (PADD.H)",     dut.rf.mem[18], 32'hFFFF_0001);
        check_val("$19 (PSUB.B)",     dut.rf.mem[19], 32'h0101_0101);
        check_val("$20 (PSUB.H)",     dut.rf.mem[20], 32'h0001_0101);
        check_val("main_mem[0] (sw)", main_mem[0],    32'h0000_000A);

        if (saw_mispredict)
            $display("[PASS] Branch mispredict redirect observed");
        else begin
            $display("[FAIL] Branch mispredict redirect never fired");
            fail_count = fail_count + 1;
        end

        if (saw_mem_w)
            $display("[PASS] Store memory writeback (mem_w) observed");
        else begin
            $display("[FAIL] Store memory writeback (mem_w) never fired");
            fail_count = fail_count + 1;
        end

        $display("==========================================================");
        if (fail_count == 0)
            $display("OVERALL RESULT: PASS (16/16 checks passed)\n");
        else
            $display("OVERALL RESULT: FAIL (%0d checks failed)\n", fail_count);

        $finish;
    end

endmodule