`timescale 1ns / 1ps

module top(clk,rst,mem_addr,mem_data,mem_w,cm,mem_rd);
input [31:0]mem_rd;
input clk,rst;
output cm,mem_w;
output [31:0]mem_addr,mem_data;

wire dr,wq,mulr,adr,subr,divr,ld,sw,beq,bne,j,br,adi,commit,rdya,emp,full,rdyl,rdylb,di,rdys,
rdysb,memw,bnch,pred,rdyb,brn,btnt,mispredict,pack,pab,pah,psb,psh,rdypa,rdyps,adb,adh,sbh,sbb;
wire [3:0] tag_rob,qj,qk,aqj,aqk,atag,bqj,bqk,btag,ldqj,ldqk,ldtag,swqk,swqj,swtag,mtag,mqj,mqk,
dtag,dqj,dqk,stag,sqj,sqk,autag,lutag,lbtag,sbtag,sutag,qkrs,qksb,swtg,butag,pstag,patag,paqj,
paqk,psqj,psqk,padtag,psbtag,sbb_tag,sbh_tag,adb_tag,adh_tag;
wire [4:0] ds_reg,fd_reg,pack_r1,pack_r2,a3_port;
wire [5:0] aop,bop,ldop,swop,mop,dop,sop,brop,r5op,r6op;
wire [6:0]paop,psop;
wire [31:0] bmo,smo,jmo,pc_op,instr,nia,ins,addr,vj,vk,imm,br_addr,avj,avk,aa,bvj,bvk,ba,ldvj,
ldvk,lda,swvj,swvk,swa,mvj,mvk,ma,dvj,dvk,da,svj,svk,sa,adopa,adopb,ldopa,ldopb,mem_addr_ld,
jlabel,swopa,swopb,mem_addr_sw,vkrs,vksb,lsab,lsdb,dtmem,adrmem,bdaddr,bta,cbtg,intg,bopa,bopb,
btadr,rec_path,cache_addr,pavj,pavk,psvj,psvk,paopa,paopb,psopa,psopb,paba,paha,
pabb,pahb,psba,psha,psbb,pshb;
wire [35:0] cdb,cdb_add,cdb_ld,cdb_br,cdb_addb,cdb_addh,cdb_subb,cdb_subh;
wire [36:0] rob_out;
wire [63:0] in_pkg,mem_pkg;

assign ins = in_pkg[31:0];
assign addr = in_pkg[63:32];
assign br = beq | bne;
assign pack = pab | pah | psb | psh;

prog_counter pc (.pci(bmo),.pco(pc_op),.clk(clk),.stl(full & ~(emp)),.rst(rst));
pc_adder pa (.in(pc_op),.op(nia));
mux_32 step_mux (.a(nia),.b(bta),.sel(pred),.o(smo));
mux_32 jump_mux (.a(smo),.b(jlabel),.sel(j),.o(jmo));
mux_32 branch_mux (.a(jmo),.b(rec_path),.sel(mispredict),.o(bmo));

ins_mem im (.a(pc_op),.rd(instr));
intruction_queue iq (.in({pc_op,instr}),.out(in_pkg),.clk(clk),.rst(rst | mispredict),
.ready(),.empty());

p_mux sr1 (.a(ins[25:21]),.b(ins[24:20]),.sel(pack),.o(pack_r1));
p_mux sr2 (.a(ins[20:16]),.b(ins[19:15]),.sel(pack),.o(pack_r2));
reg_file rf (.a1(pack_r1),.a2(pack_r2),.a3(rob_out[36:32]),.rd1(vj),.rd2(vk),.wd3(rob_out[31:0]),
.wq3(tag_rob),.q1(qj),.q2(qk),.clk(clk),.we3(commit),.wqe(((wq|pack) & (~(full)))),.rst(rst),
.aq3(fd_reg));

sign_extend se1 (.in(ins[15:0]),.out(imm));

p_mux dest_reg (.a(ins[20:16]),.b(ins[15:11]),.sel(dr),.o(ds_reg));
p_mux pk_reg (.a(ds_reg),.b(ins[11:7]),.o(fd_reg),.sel(pack));
rob r (.dr(fd_reg),.rn(tag_rob),.rst(rst),.clk(clk),.out(rob_out),.cdb(cdb),.commit(commit),
.empty(emp),.full(full),.w(memw),.tg(swtg),.op(ins[31:26]),.ins_adr(intg),.br_adr(cbtg),
.rec_adr(br_addr),.brn(brn),.mi(btnt),.clr(mispredict));

controlunit cu (.op(ins[31:26]),.func(ins[5:0]),.dr(dr),.wq(wq),.mulr(mulr),.adr(adr),
.subr(subr),.divr(divr),.ld(ld),.sw(sw),.beq(beq),.bne(bne),.adi(adi));

issue_logic il (.rdya(rdya),.rdyb(rdyb),.rdys(rdys),.rdyld(rdyl),.rdysw(rdys),.adr(adr),
.adi(adi),.subr(subr),.mulr(mulr),.divr(divr),.ld(ld),.sw(sw),.br(br),.vj(vj),.vk(vk),
.qj(qj),.qk(qk),.op(ins[31:26]),.a(imm),.tag(tag_rob),.addr_in(addr),.addr_out(br_addr),
.avj(avj),.avk(avk),.aqj(aqj),.aqk(aqk),.aa(aa),.aop(aop),.atag(atag),.bvj(bvj),.bvk(bvk),
.bqj(bqj),.bqk(bqk),.bop(bop),.btag(btag),.ba(ba),.ldop(ldop),.ldvj(ldvj),.ldvk(ldvk),
.ldqj(ldqj),.ldqk(ldqk),.lda(lda),.ldtag(ldtag),.swop(swop),.swvj(swvj),.swvk(swvk),
.swqj(swqj),.swqk(swqk),.swtag(swtag),.swa(swa),.mop(mop),.mvj(mvj),.mvk(mvk),.mqj(mqj),
.mqk(mqk),.mtag(mtag),.ma(ma),.dop(dop),.dvj(dvj),.dvk(dvk),.dqj(dqj),.dqk(dqk),.dtag(dtag),
.da(da),.sop(sop),.svj(svj),.svk(svk),.sqj(sqj),.sqk(sqk),.stag(stag),.sa(sa));

//Add
reservation_station r1 (.rn(atag),.op(aop),.q1(aqj),.q2(aqk),.rd1(avj),.rd2(avk),.a(aa),.opa(adopa),
.opb(adopb),.tag(autag),.cdb(cdb),.clk(clk),.ready(rdya),.clr(rst | mispredict));
int_add ia (.opa(adopa),.opb(adopb),.tag(autag),.cdb(cdb_add));

//Load
reservation_station r2 (.rn(ldtag),.op(ldop),.q1(ldqj),.q2(ldqk),.rd1(ldvj),.rd2(ldvk),.clk(clk),
.a(lda),.tag(lutag),.opa(ldopa),.opb(ldopb),.cdb(cdb),.ready(rdyl),.clr(rst | mispredict));
addr_unit_ld au1 (.a(ldopa),.b(ldopb),.mem_adr(mem_addr_ld),.tag_out(lbtag),.tag(lutag));
lb buffer1 (.clk(clk),.in(mem_addr_ld),.cdb(cdb_ld),.swa(lsab),.tg(lbtag),.ready(rdylb),.sbdata(lsdb),
.di(di),.addr(adrmem),.memdata(dtmem),.rst(rst));

//Store
reservation_station r3 (.rn(swtag),.op(swop),.q1(swqj),.q2(swqk),.rd1(swvj),.rd2(swvk),.clk(clk),
.a(swa),.tag(sutag),.opa(swopa),.opb(swopb),.cdb(cdb),.ready(rdys),.qko(qkrs),.vko(vkrs),
.clr(rst | mispredict));
addr_unit_sw au2 (.a(swopa),.b(swopb),.tg(sutag),.tgo(sbtag),.qk(qkrs),.vk(vkrs),.qko(qksb),
.vko(vksb),.addr_out(mem_addr_sw));
sb buffer2 (.clk(clk),.a(mem_addr_sw),.out(mem_pkg),.tg(sbtag),.qk(qksb),.vk(vksb),.swa(lsab),
.dta(lsdb),.di(di),.ready(rdysb),.cdb(cdb),.tgc(swtg),.rst(rst));

//Data Memory Cache
dm_cache dm1 (.addr(cache_addr),.addr_m(mem_addr),.rd(dtmem),.wd(mem_pkg[31:0]),.rst(rst)
,.mrd(mem_rd),.mwd(mem_data),.clk(clk),.w(memw),.m(cm),.wr(mem_w));
mux_32 addr_mux (.a(adrmem),.b(mem_pkg[63:32]),.sel(memw),.o(cache_addr));

//Jump
jdecoder jd (.op(instr[31:26]),.j(j),.label(instr[25:0]),.jtg(jlabel),.addr(nia[31:28]));

//Beq & Bne
budecoder bd (.branch(bnch),.op(instr[31:26]));
bht bb (.mis_ind(intg[31:28]),.mis_ver(intg[26:0]),.bta({{16{instr[15]}},instr[15:0]}),.br(bnch),
.taken(pred),.mis_tg(cbtg),.btp(bta),.in_ind(pc_op[31:28]),.in_ver(pc_op[26:0]),.m(btnt),
.miss(mispredict),.recovery(rec_path),.rst(rst),.clk(clk));

reservation_station r4 (.rn(btag),.op(bop),.q1(bqj),.q2(bqk),.rd1(bvj),.rd2(bvk),.clk(clk),
.a(ba),.tag(butag),.opa(bopa),.opb(bopb),.cdb(cdb),.ready(rdyb),.addro(btadr),.opc(brop),
.clr(rst | mispredict));
bu bru (.in1(bopa),.in2(bopb),.imm(btadr),.cdb(cdb_br),.tag(butag),.brsig(brn),.op(brop));


cdb_arb car (.cdb_add(cdb_add),.cdb_ld(cdb_ld),.cdb_br(cdb_br),.cdb_addb(cdb_addb),
.cdb_addh(cdb_addh),.cdb_subb(cdb_subb),.cdb_subh(cdb_subh),.cdb(cdb));
/*
dirty retirement if the cache is idle
*/

//DLP
simd_decoder sdc1 (.op(ins[31:25]),.pab(pab),.pah(pah),.psb(psb),.psh(psh));
simd_issue si1 (.pab(pab),.psh(psh),.psb(psb),.pah(pah),.vj(vj),.vk(vk),.qj(qj),.qk(qk),
.pavj(pavj),.pavk(pavk),.paqk(paqk),.paqj(paqj),.tag(tag_rob),.op(ins[31:25]),.paop(paop),
.psop(psop),.patag(patag),.pstag(pstag),.psvj(psvj),.psvk(psvk),.psqj(psqj),.psqk(psqk),
.rdypa(rdypa),.rdyps(rdyps));

reservation_station r5 (.clk(clk),.op(paop[5:0]),.q1(paqj),.q2(paqk),.rd1(pavj),.rd2(pavk),.opa(paopa),
.opb(paopb),.rn(patag),.cdb(cdb),.ready(rdypa),.tag(padtag),.opc(r5op),.clr(rst | mispredict));
packed_logic pl (.op(r5op),.pah(adh));
dmux_32 d1 (.in(paopa),.a(paba),.b(paha),.sel(adh));
dmux_32 d2 (.in(paopb),.a(pabb),.b(pahb),.sel(adh));
f_dmux fdm1 (.sel(adh),.a(adb_tag),.b(adh_tag),.in(padtag));
addb dlpab (.tg(adb_tag),.opa(paba),.opb(pabb),.cdb(cdb_addb));
addh dlpah (.opa(paha),.opb(pahb),.cdb(cdb_addh),.tg(adh_tag));

reservation_station r6 (.clk(clk),.op(psop[5:0]),.rd1(psvj),.rd2(psvk),.q1(psqj),.q2(psqk),.opa(psopa),
.opb(psopb),.rn(pstag),.cdb(cdb),.ready(rdyps),.tag(psbtag),.opc(r6op),.clr(rst | mispredict));
packed_logic p2 (.op(r6op),.psh(sbh));
dmux_32 d3 (.in(psopa),.a(psba),.b(psha),.sel(sbh));
dmux_32 d4 (.in(psopb),.a(psbb),.b(pshb),.sel(sbh));
f_dmux fdm2 (.sel(sbh),.a(sbb_tag),.b(sbh_tag),.in(psbtag));
subb dlpsb (.tg(sbb_tag),.opa(psba),.opb(psbb),.cdb(cdb_subb));
subh dlpsh (.tg(sbh_tag),.opa(psha),.opb(pshb),.cdb(cdb_subh));
endmodule
