module reservation_station(clk,clr,op,opc,rd1,rd2,q1,q2,cdb,a,opa,opb,rn,tag,ready,qko,vko,addro);
input [5:0]op;
input [31:0]rd1,rd2;
input [3:0]q1,q2,rn;
input [31:0]a;
input [35:0]cdb;
input clk,clr;
output reg ready;
output reg [3:0]qko;
output reg [31:0]vko,addro;
output reg [31:0]opa,opb;
output reg [5:0]opc;
output reg [3:0]tag;

reg [3:0] num [0:8];
reg [5:0] opr [0:8];
reg [31:0] vj [0:8];
reg [31:0] vk [0:8];
reg [3:0] qj [0:8];
reg [3:0] qk [0:8];
reg [31:0] addr [0:8];
reg wtj [0:8];
reg wtk [0:8];

integer i,free_count;
reg loaded,fired;

always@ (posedge clk)
begin
    if (clr == 1'b1) begin
        ready <= 1'b1;
        tag <= 4'b0000;
        opa <= 32'b0;
        opb <= 32'b0;
        opc <= 6'b000000;
        qko <= 4'b0000;
        vko <= 32'b0;
        addro <= 32'b0;
        for (i=0; i<9; i=i+1) begin
            num[i] <= 4'b0000;
            opr[i] <= 6'b000000;
            qj[i] <= 4'b0000;
            qk[i] <= 4'b0000;
            vj[i] <= 32'b0;
            vk[i] <= 32'b0;
            addr[i] <= 32'b0;
            wtj[i] <= 1'b1;
            wtk[i] <= 1'b1;
        end
    end
    else begin
        loaded = 1'b0;
        if (rn != 4'b0000) begin
            for (i=0; i<9; i=i+1) begin
                if (loaded == 1'b0 && num[i] == 4'b0000) begin
                    num[i] <= rn;
                    opr[i] <= op;
                    addr[i] <= a;

                    if (q1 != 4'b0000 && q1 == cdb[35:32]) begin
                        vj[i] <= cdb[31:0];
                        qj[i] <= 4'b0000;
                        wtj[i] <= 1'b0;
                    end
                    else begin
                        vj[i] <= rd1;
                        qj[i] <= q1;
                        if (q1 != 4'b0000)
                            wtj[i] <= 1'b1;
                        else
                            wtj[i] <= 1'b0;
                    end

                    if (q2 != 4'b0000 && q2 == cdb[35:32]) begin
                        vk[i] <= cdb[31:0];
                        qk[i] <= 4'b0000;
                        wtk[i] <= 1'b0;
                    end
                    else begin
                        vk[i] <= rd2;
                        qk[i] <= q2;
                        if (q2 != 4'b0000)
                            wtk[i] <= 1'b1;
                        else
                            wtk[i] <= 1'b0;
                    end

                    loaded = 1'b1;
                end
            end
        end

        for (i=0; i<9; i=i+1) begin
            if (num[i] != 4'b0000) begin
                if (qj[i] != 4'b0000 && qj[i] == cdb[35:32]) begin
                    vj[i] <= cdb[31:0];
                    qj[i] <= 4'b0000;
                    wtj[i] <= 1'b0;
                end
                if (qk[i] != 4'b0000 && qk[i] == cdb[35:32]) begin
                    vk[i] <= cdb[31:0];
                    qk[i] <= 4'b0000;
                    wtk[i] <= 1'b0;
                end
            end
        end

        fired = 1'b0;
        if (!((opc != 6'b100011 && opc != 6'b101011) && tag != 4'b0000 && cdb[35:32] != tag)) begin
            tag <= 4'b0000;
            for (i=0; i<9; i=i+1) begin
                if (fired == 1'b0 && num[i] != 4'b0000) begin
                    if (opr[i] == 6'b000000 || opr[i] == 6'b000010 || opr[i] == 6'b100000 || opr[i] == 6'b100010) begin
                        if (wtj[i] == 1'b0 && wtk[i] == 1'b0) begin
                            opa <= vj[i];
                            opb <= vk[i];
                            tag <= num[i];
                            opc <= opr[i];
                            num[i] <= 4'b0000;
                            fired = 1'b1;
                        end
                    end
                    else if (opr[i] == 6'b101011) begin
                        if (wtj[i] == 1'b0 && wtk[i] == 1'b0) begin
                            opa <= vj[i];
                            opb <= addr[i];
                            tag <= num[i];
                            opc <= opr[i];
                            qko <= 4'b0000;
                            vko <= vk[i];
                            num[i] <= 4'b0000;
                            fired = 1'b1;
                        end
                        else if (wtj[i] == 1'b0 && wtk[i] == 1'b1) begin
                            opa <= vj[i];
                            opb <= addr[i];
                            tag <= num[i];
                            opc <= opr[i];
                            if (qk[i] == cdb[35:32] && cdb[35:32] != 4'b0000) begin
                                qko <= 4'b0000;
                                vko <= cdb[31:0];
                            end
                            else begin
                                qko <= qk[i];
                            end
                            num[i] <= 4'b0000;
                            fired = 1'b1;
                        end
                    end
                    else if (opr[i] == 6'b000100 || opr[i] == 6'b000101) begin
                        if (wtj[i] == 1'b0 && wtk[i] == 1'b0) begin
                            opa <= vj[i];
                            opb <= vk[i];
                            tag <= num[i];
                            addro <= addr[i];
                            opc <= opr[i];
                            num[i] <= 4'b0000;
                            fired = 1'b1;
                        end
                    end
                    else begin
                        if (wtj[i] == 1'b0) begin
                            opa <= vj[i];
                            opb <= addr[i];
                            tag <= num[i];
                            opc <= opr[i];
                            num[i] <= 4'b0000;
                            fired = 1'b1;
                        end
                    end
                end
            end
        end

        free_count = 0;
        for (i=0; i<9; i=i+1) begin
            if (num[i] == 4'b0000) begin
                free_count = free_count + 1;
            end
        end
        if ((free_count - loaded + fired) > 0)
            ready <= 1'b1;
        else
            ready <= 1'b0;
    end
end
endmodule