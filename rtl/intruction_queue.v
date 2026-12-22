module intruction_queue(in, out, clk, ready, empty, rst);
input clk, rst;
input [63:0]in;
output ready, empty;
output reg [63:0]out;

reg [63:0] mem [0:7];

reg [2:0] op_ptr;
reg [2:0] ip_ptr;

integer i;

assign empty = (op_ptr == ip_ptr) ? 1'b1 : 1'b0;
assign ready = ((ip_ptr + 3'd1) == op_ptr) ? 1'b0 : 1'b1;

always@ (posedge clk)
begin
    if (rst) begin
        for (i=0; i<8; i=i+1) begin
            mem[i] <= 64'h0;
        end
        ip_ptr <= 3'b0;
        op_ptr <= 3'b0;
        out <= 64'h0;
    end
    else begin
        if (ready) begin
        mem[ip_ptr] <= in;
        if (ip_ptr == 3'b111) begin
            ip_ptr <= 3'b000;
        end
        else begin
            ip_ptr <= ip_ptr + 1'b1;
        end
        end
        if (!empty) begin
            out <= mem[op_ptr];
            if (op_ptr == 3'b111) begin
                op_ptr <= 3'b000;
            end
            else begin
                op_ptr <= op_ptr + 1'b1;
            end
        end
    end
end
endmodule