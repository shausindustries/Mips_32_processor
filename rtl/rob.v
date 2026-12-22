module rob(dr,cdb,clk,empty,rst,rn,commit,out,full,tg,w,rec_adr,op,ins_adr,br_adr,brn,mi,clr);
input clk,rst,brn,clr;
input [5:0]op;
input [4:0]dr;
input [31:0]rec_adr;
input [35:0]cdb;
output reg commit,full,empty,w,mi;
output reg [36:0]out;
output reg [3:0]rn,tg;
output reg [31:0]ins_adr,br_adr;

reg [5:0] opc [0:15];
reg [3:0] tag [0:15];
reg [31:0] rec_path [0:15];
reg [4:0] rd [0:15]; 
reg [31:0] value [0:15];
reg m [0:15];
reg ready [0:15];

reg [3:0] op_ptr;
reg [3:0] ip_ptr;
reg [3:0] stl_ptr;

integer i,j;

always @(*) rn = ip_ptr + 4'd1;

always@ (posedge clk)
begin
    if (rst || clr) begin
        ip_ptr <= 4'b0000;
        op_ptr <= 4'b0000;
        empty <= 1'b1;
        full <= 1'b0;
        w <= 1'b0;
        commit <= 1'b0;
        ins_adr <= 32'b0;
        br_adr <= 32'b0;
        mi <= 1'b0;
        for (i = 0; i<16 ; i = i+1) begin
            opc[i] <= 6'b000000;
            tag[i] <= 4'b0000;
            rec_path[i] <= 32'b0;
            rd[i] <= 5'b00000;
            value[i] <= 32'b0;
            m[i] <= 1'b0;
            ready[i] <= 1'b0;
        end
    end
    else begin
        if (op != 6'b000000 || dr != 5'b00000) begin
            opc[ip_ptr] <= op;
            rd[ip_ptr] <= dr;
            rec_path[ip_ptr] <= rec_adr;
            if (op == 6'b101011) begin
                ready[ip_ptr] <= 1'b1;
            end
            tag[ip_ptr] = ip_ptr + 4'b1; 
            rn = tag[ip_ptr];
            ip_ptr <= (ip_ptr == 4'd14) ? 4'd0 : ip_ptr + 4'd1;
        end
        for (j=0; j<16; j=j+1) begin
            if (cdb[35:32] == tag[j] && cdb[35:32] != 4'b0000) begin
                if (opc[j] == 6'b000100 || opc[j] == 6'b000101) begin
                    m[j] <= brn;
                end
                value[j] <= cdb[31:0];
                ready[j] <= 1'b1;
                end
        end

        commit <= 1'b0;
        w <= 1'b0;
        tg <= 4'b0000;
        ins_adr <= 32'b0;
        mi <= 1'b0;
        if (tag[op_ptr] != 4'b0000 && ready[op_ptr] == 1'b1 && mi == 1'b0) begin
            if (opc[op_ptr] == 6'b101011) begin
                tg <= tag[op_ptr];
                w <= 1'b1;
            end
            else if (opc[op_ptr] == 6'b000100 || opc[op_ptr] == 6'b000101) begin
                ins_adr <= rec_path[op_ptr];
                br_adr <= value[op_ptr];
                mi <= m[op_ptr];
            end
            else begin
                out <= {rd[op_ptr], value[op_ptr]};
                commit <= 1'b1;
            end
            tag[op_ptr] <= 4'b0000;
            ready[op_ptr] <= 1'b0;
            op_ptr <= (op_ptr == 4'd14) ? 4'd0 : op_ptr + 4'd1;
        end
        empty <= (ip_ptr == op_ptr);
        full <= (((ip_ptr == 4'd14) ? 4'd0 : ip_ptr + 4'd1) == op_ptr);
    end
end
endmodule