// rtl/core/hazard_unit.v
// Detect load-use hazard: if ID/EX is LW (MemRead=1) and ID uses same reg next.
module hazard_unit(
  input  wire        idex_memread,
  input  wire [4:0]  idex_rt,
  input  wire [4:0]  ifid_rs,
  input  wire [4:0]  ifid_rt,
  input  wire        id_uses_rs,
  input  wire        id_uses_rt,
  output reg         stall,       // freeze PC and IF/ID
  output reg         flush_idex   // insert bubble in ID/EX
);
  always @* begin
    stall     = 1'b0;
    flush_idex= 1'b0;
    if (idex_memread &&
        ((id_uses_rs && (idex_rt == ifid_rs)) ||
         (id_uses_rt && (idex_rt == ifid_rt)))) begin
      stall      = 1'b1;
      flush_idex = 1'b1;
    end
  end
endmodule
