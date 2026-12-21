module sb(clk,a,out,tg,qk,vk,swa,dta,di,ready,cdb,tgc,rst);
input clk,di,rst;
input [3:0]tg,qk,tgc;
input [31:0]vk,a;
input [35:0]cdb;
output reg ready;
output reg [31:0]swa,dta;
output reg [63:0]out;

reg [3:0] tag [0:6];
reg [3:0] qki [0:6];
reg [31:0] data [0:6];
reg [31:0] address [0:6];
reg rdy [0:6];

integer i, j;
reg [2:0] ptr;

always @(posedge clk) begin
    if (rst == 1'b1) begin
        for (i = 0; i < 7; i = i + 1) begin
            tag[i] <= 4'b0000;
            qki[i] <= 4'b0000;
            data[i] <= 32'b0;
            address[i] <= 32'b0;
            rdy[i] <= 1'b0;
        end
        ptr <= 3'd0;
        out <= 64'b0;
    end
    else begin
        if (tg != 4'b0000) begin
            tag[ptr] <= tg;
            address[ptr] <= a;
            if (qk == 4'b0000) begin
                qki[ptr]  <= 4'b0000;
                data[ptr] <= vk;
                rdy[ptr] <= 1'b1;
            end
            else if (qk == cdb[35:32]) begin
                qki[ptr] <= 4'b0000;
                data[ptr] <= cdb[31:0];
                rdy[ptr] <= 1'b1;
            end
            else begin
                qki[ptr] <= qk;
                rdy[ptr] <= 1'b0;
            end
            ptr <= (ptr == 3'd6) ? 3'd0 : ptr + 3'd1;
        end

        // 2. Snoop CDB for waiting stores
        for (i = 0; i < 7; i = i + 1) begin
            if (tag[i] != 4'b0000 && rdy[i] == 1'b0 && cdb[35:32] != 4'b0000 && qki[i] == cdb[35:32]) begin
                data[i] <= cdb[31:0];
                qki[i] <= 4'b0000;
                rdy[i] <= 1'b1;
            end
        end

        // 3. Retire on commit
        for (i = 0; i < 7; i = i + 1) begin
            if (tag[i] != 4'b0000 && rdy[i] == 1'b1 && tgc == tag[i]) begin
                out <= {address[i], data[i]};
                tag[i] <= 4'b0000;
                rdy[i] <= 1'b0;
            end
        end
    end
end

always @(*) begin
    ready = 1'b0;
    swa = 32'hFFFF_FFFF;
    dta = 32'b0;
    for (j = 0; j < 7; j = j + 1) begin
        if (tag[j] != 4'b0000 && rdy[j] == 1'b1) begin
            ready = 1'b1;
            swa = address[j];
            dta = data[j];
        end
    end
end
endmodule