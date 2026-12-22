module bht(
    input [3:0]in_ind,mis_ind,
    input [26:0]in_ver,mis_ver,
    input [31:0]bta,mis_tg,
    input m,br,rst,clk,
    output reg taken,miss,
    output reg [31:0]btp,recovery
);

reg [3:0] index [0:15];
reg [26:0] tag [0:15];
reg [1:0] stat [0:15];
reg [31:0] btb [0:15];
reg valid [0:15];
reg [3:0] bht_ptr;

integer i;
reg hit;

always @(posedge clk) begin
    if (rst) begin
        taken    <= 1'b0;
        miss     <= 1'b0;
        btp      <= 32'b0;
        recovery <= 32'b0;
        bht_ptr  <= 4'd0;
        for (i = 0; i < 16; i = i + 1) begin
            index[i] <= 4'b0;
            tag[i]   <= 27'b0;
            stat[i]  <= 2'b00;
            btb[i]   <= 32'b0;
            valid[i] <= 1'b0;
        end
    end
    else begin
        taken <= 1'b0;
        miss  <= 1'b0;

        // 1. Fetch lookup / insert new branch
        if (br == 1'b1) begin
            hit = 1'b0;
            for (i = 0; i < 16; i = i + 1) begin
                if (valid[i] && index[i] == in_ind && tag[i] == in_ver) begin
                    hit = 1'b1;
                    if (stat[i][1] == 1'b1) begin
                        taken <= 1'b1;
                        btp   <= btb[i];
                    end
                end
            end
            if (!hit) begin
                valid[bht_ptr] <= 1'b1;
                index[bht_ptr] <= in_ind;
                tag[bht_ptr]   <= in_ver;
                stat[bht_ptr]  <= 2'b00;
                btb[bht_ptr]   <= bta;
                bht_ptr        <= bht_ptr + 4'd1;
            end
        end

        // 2. Commit resolution & mispredict recovery
        if (mis_ind != 4'b0 || mis_ver != 27'b0) begin
            for (i = 0; i < 16; i = i + 1) begin
                if (valid[i] && index[i] == mis_ind && tag[i] == mis_ver) begin
                    if (m == 1'b1) begin
                        if (stat[i][1] == 1'b0 || btb[i] != mis_tg) begin
                            miss     <= 1'b1;
                            recovery <= mis_tg;
                            btb[i]   <= mis_tg;
                        end
                        if (stat[i] != 2'b11)
                            stat[i] <= stat[i] + 2'b01;
                    end
                    else begin
                        if (stat[i][1] == 1'b1) begin
                            miss     <= 1'b1;
                            recovery <= {mis_ind, 1'b0, mis_ver} + 32'd4;
                        end
                        if (stat[i] != 2'b00)
                            stat[i] <= stat[i] - 2'b01;
                    end
                end
            end
        end
    end
end
endmodule