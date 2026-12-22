module bu(in1,in2,cdb,imm,tag,brsig,op);
input [31:0]in1,in2,imm;
input [5:0]op;
input [3:0]tag;
output reg [35:0]cdb;
output reg brsig;

always @(*) begin
    brsig = 1'b0;
    cdb   = 36'b0;
    if (tag != 4'b0000) begin
        cdb = {tag, imm};
        if (op == 6'b000100) begin
            brsig = (in1 == in2);
        end
        else if (op == 6'b000101) begin
            brsig = (in1 != in2);
        end
    end
end
endmodule