module cdb_arb (
    input  [35:0] cdb_add, cdb_ld, cdb_br, cdb_addb, cdb_addh, cdb_subb, cdb_subh,
    output reg [35:0] cdb
);
    always @(*) begin
        if      (cdb_add[35:32]  != 4'b0000) cdb = cdb_add;
        else if (cdb_ld[35:32]   != 4'b0000) cdb = cdb_ld;
        else if (cdb_br[35:32]   != 4'b0000) cdb = cdb_br;
        else if (cdb_addb[35:32] != 4'b0000) cdb = cdb_addb;
        else if (cdb_addh[35:32] != 4'b0000) cdb = cdb_addh;
        else if (cdb_subb[35:32] != 4'b0000) cdb = cdb_subb;
        else if (cdb_subh[35:32] != 4'b0000) cdb = cdb_subh;
        else                                 cdb = 36'b0;
    end
endmodule