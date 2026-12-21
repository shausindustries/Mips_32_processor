module lb(clk,in,cdb,swa,tg,ready,memdata,di,sbdata,addr,rst);
input clk,rst;
input [3:0]tg;
input [31:0]in,swa,memdata,sbdata;
output reg ready,di;
output reg [31:0]addr;
output reg [35:0]cdb;

reg [3:0] tag [0:6];
reg [31:0] load_buffer [0:6];
reg rdsig [0:6];

integer i;
reg [2:0] ptr, rd_ptr;

always @(posedge clk) begin
    if (rst == 1'b1) begin
        for (i = 0; i < 7; i = i + 1) begin
            tag[i]         <= 4'b0000;
            load_buffer[i] <= 32'b0;
            rdsig[i]       <= 1'b0;
        end
        ptr    <= 3'd0;
        rd_ptr <= 3'd0;
        ready  <= 1'b0;
    end
    else begin
        if (tg != 4'b0000) begin
            tag[ptr]         <= tg;
            load_buffer[ptr] <= in;
            rdsig[ptr]       <= 1'b1;
            ptr              <= (ptr == 3'd6) ? 3'd0 : ptr + 3'd1;
        end

        if (tag[rd_ptr] != 4'b0000) begin
            tag[rd_ptr]   <= 4'b0000;
            rdsig[rd_ptr] <= 1'b0;
            rd_ptr        <= (rd_ptr == 3'd6) ? 3'd0 : rd_ptr + 3'd1;
        end
    end
end

always @(*) begin
    di   = 1'b0;
    addr = 32'b0;
    cdb  = 36'b0;
    if (tag[rd_ptr] != 4'b0000) begin
        if (load_buffer[rd_ptr] == swa) begin
            di  = 1'b1;
            cdb = {tag[rd_ptr], sbdata};
        end
        else begin
            addr = load_buffer[rd_ptr];
            cdb  = {tag[rd_ptr], memdata};
        end
    end
end
endmodule