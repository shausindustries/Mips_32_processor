module int_add(opa,opb,tag,cdb);
input [31:0] opa, opb;
input [3:0] tag;
output [35:0]cdb;

wire [31:0] out;

assign out = opa + opb;
assign cdb = (tag != 4'b0000) ? {tag, out} : 36'bz;

endmodule