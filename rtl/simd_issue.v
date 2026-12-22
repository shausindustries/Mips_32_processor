module simd_issue (psh,psb,pah,pab,vj,vk,qj,qk,tag,patag,pavj,pavk,paqj,paqk,pstag,psvj,psvk,op
,paop,psqk,psqj,psop,rdypa,rdyps);
input psh,psb,pah,pab,rdypa,rdyps;
input [31:0]vj,vk;
input [6:0]op;
input [3:0]qj,qk,tag;
output reg [6:0]paop,psop;
output reg [31:0]pavj,pavk,psvj,psvk;
output reg [3:0]paqj,paqk,psqk,psqj,patag,pstag;

always@ (*)
begin
    patag = 4'b0000;
    pavj = 32'b0;
    pavk = 32'b0;
    paqj = 4'b0000;
    paqk = 4'b0000;
    paop = 7'b0;
    pstag = 4'b0000;
    psvj = 32'b0;
    psvk = 32'b0;
    psqj = 4'b0000;
    psqk = 4'b0000;
    psop = 7'b0;
    if (pab | pah) begin
        if (rdypa == 1'b1) begin
            patag = tag;
            pavj = vj;
            pavk = vk;
            paqj = qj;
            paqk = qk; 
            paop = op;
        end
    end
    else if (psh | psb) begin
        if (rdyps == 1'b1) begin
            pstag = tag;
            psvj = vj;
            psvk = vk;
            psqj = qj;
            psqk = qk;
            psop = op; 
        end
    end
end
endmodule