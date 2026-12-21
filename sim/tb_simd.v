`timescale 1ns / 1ps

module tb_simd;
reg clk, rst;
reg [6:0] op;
reg [3:0] tag_in, qj, qk;
reg [31:0] vj, vk;

wire pab, pah, psb, psh;
wire rdypa, rdyps, adh, sbh;
wire [5:0] paop, psop, r5op, r6op;
wire [3:0] patag, pstag, paqj, paqk, psqj, psqk;
wire [3:0] padtag, psbtag, adb_tag, adh_tag, sbb_tag, sbh_tag;
wire [31:0] pavj, pavk, psvj, psvk;
wire [31:0] paopa, paopb, psopa, psopb;
wire [31:0] paba, pabb, paha, pahb, psba, psbb, psha, pshb;
wire [35:0] cdb_addb, cdb_addh, cdb_subb, cdb_subh, cdb;

// Simple 4-way CDB mux for standalone SIMD verification
assign cdb = (cdb_addb[35:32] !== 4'b0000 && cdb_addb[35:32] !== 4'bzzzz) ? cdb_addb :
             (cdb_addh[35:32] !== 4'b0000 && cdb_addh[35:32] !== 4'bzzzz) ? cdb_addh :
             (cdb_subb[35:32] !== 4'b0000 && cdb_subb[35:32] !== 4'bzzzz) ? cdb_subb :
             (cdb_subh[35:32] !== 4'b0000 && cdb_subh[35:32] !== 4'bzzzz) ? cdb_subh : 36'b0;

// SIMD Datapath (7-bit ins[31:25] op into simd_decoder & simd_issue)
simd_decoder sdc1 (.op(op), .pab(pab), .pah(pah), .psb(psb), .psh(psh));
simd_issue si1 (
    .pab(pab), .psh(psh), .psb(psb), .pah(pah),
    .vj(vj), .vk(vk), .qj(qj), .qk(qk),
    .pavj(pavj), .pavk(pavk), .paqk(paqk), .paqj(paqj),
    .tag(tag_in), .op(op), .paop(paop), .psop(psop),
    .patag(patag), .pstag(pstag),
    .psvj(psvj), .psvk(psvk), .psqj(psqj), .psqk(psqk),
    .rdypa(rdypa), .rdyps(rdyps)
);

reservation_station r5 (
    .clk(clk), .clr(rst), .op(paop), .q1(paqj), .q2(paqk),
    .rd1(pavj), .rd2(pavk), .a(32'b0),
    .opa(paopa), .opb(paopb), .rn(patag), .cdb(cdb),
    .ready(rdypa), .tag(padtag), .opc(r5op)
);
packed_logic pl (.op(r5op), .pah(adh), .pab(), .psb(), .psh());
dmux_32 d1 (.in(paopa), .a(paba), .b(paha), .sel(adh));
dmux_32 d2 (.in(paopb), .a(pabb), .b(pahb), .sel(adh));
f_dmux fdm1 (.sel(adh), .a(adb_tag), .b(adh_tag), .in(padtag));
addb dlpab (.tg(adb_tag), .opa(paba), .opb(pabb), .cdb(cdb_addb));
addh dlpah (.opa(paha), .opb(pahb), .cdb(cdb_addh), .tg(adh_tag));

reservation_station r6 (
    .clk(clk), .clr(rst), .op(psop), .q1(psqj), .q2(psqk),
    .rd1(psvj), .rd2(psvk), .a(32'b0),
    .opa(psopa), .opb(psopb), .rn(pstag), .cdb(cdb),
    .ready(rdyps), .tag(psbtag), .opc(r6op)
);
packed_logic p2 (.op(r6op), .psh(sbh), .pab(), .pah(), .psb());
dmux_32 d3 (.in(psopa), .a(psba), .b(psha), .sel(sbh));
dmux_32 d4 (.in(psopb), .a(psbb), .b(pshb), .sel(sbh));
f_dmux fdm2 (.sel(sbh), .a(sbb_tag), .b(sbh_tag), .in(psbtag));
subb dlpsb (.tg(sbb_tag), .opa(psba), .opb(psbb), .cdb(cdb_subb));
subh dlpsh (.tg(sbh_tag), .opa(psha), .opb(pshb), .cdb(cdb_subh));

// 100 MHz clock (10 ns period)
initial clk = 1'b0;
always #5 clk = ~clk;

task run_simd_op;
    input [6:0]  t_op;
    input [3:0]  t_tag;
    input [31:0] t_vj;
    input [31:0] t_vk;
    input [31:0] expected;
    input [63:0] label;
    begin
        @(negedge clk);
        op     = t_op;
        tag_in = t_tag;
        vj     = t_vj;
        vk     = t_vk;
        qj     = 4'b0000;
        qk     = 4'b0000;
        @(posedge clk); // RS loads
        @(negedge clk);
        op     = 7'd0; // idle (non-SIMD)
        tag_in = 4'b0000;
        @(posedge clk); // RS fires to functional unit
        #1;
        if (cdb === {t_tag, expected})
            $display("PASS [%0s] tag=%0h : %h op %h => %h", label, t_tag, t_vj, t_vk, cdb[31:0]);
        else
            $display("FAIL [%0s] tag=%0h : got cdb=%h (expected %h)", label, t_tag, cdb, {t_tag, expected});
        @(posedge clk); // 1 idle cycle
    end
endtask

initial begin
    $dumpfile("simd_wave.vcd");
    $dumpvars(0, tb_simd);

    rst    = 1'b1;
    op     = 7'd0;
    tag_in = 4'b0000;
    qj     = 4'b0000;
    qk     = 4'b0000;
    vj     = 32'b0;
    vk     = 32'b0;

    repeat (2) @(posedge clk);
    @(negedge clk);
    rst = 1'b0;

    // 1. PAB (7'd66 = 7'b1000010): 4x8-bit add (normal + lane wraparound)
    run_simd_op(7'd66, 4'h1, 32'h01020304, 32'h10203040, 32'h11223344, "PAB_NORM");
    run_simd_op(7'd66, 4'h2, 32'hFF01FF01, 32'h01010101, 32'h00020002, "PAB_WRAP");

    // 2. PAH (7'd64 = 7'b1000000): 2x16-bit add (normal + lane wraparound)
    run_simd_op(7'd64, 4'h3, 32'h00010002, 32'h00100020, 32'h00110022, "PAH_NORM");
    run_simd_op(7'd64, 4'h4, 32'hFFFF0001, 32'h0001FFFF, 32'h00000000, "PAH_WRAP");

    // 3. PSB (7'd98 = 7'b1100010): 4x8-bit sub (normal + lane borrow isolation)
    run_simd_op(7'd98, 4'h5, 32'h50403020, 32'h10201010, 32'h40202010, "PSB_NORM");
    run_simd_op(7'd98, 4'h6, 32'h00050005, 32'h01010101, 32'hFF04FF04, "PSB_WRAP");

    // 4. PSH (7'd96 = 7'b1100000): 2x16-bit sub (normal + lane borrow isolation)
    run_simd_op(7'd96, 4'h7, 32'h00500030, 32'h00100020, 32'h00400010, "PSH_NORM");
    run_simd_op(7'd96, 4'h8, 32'h00000005, 32'h00010001, 32'hFFFF0004, "PSH_WRAP");

    #20;
    $finish;
end
endmodule
