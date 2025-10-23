// rtl/core/forwarding_unit.v
// Selects sources for EX stage A/B to avoid RAW hazards.
// forwardA/B: 00->ID/EX, 10->EX/MEM, 01->MEM/WB (priority EX/MEM over MEM/WB)
module forwarding_unit(
  input  wire        exmem_regwrite,
  input  wire [4:0]  exmem_rd,
  input  wire        memwb_regwrite,
  input  wire [4:0]  memwb_rd,
  input  wire [4:0]  idex_rs,
  input  wire [4:0]  idex_rt,
  output reg  [1:0]  forwardA,
  output reg  [1:0]  forwardB
);
  always @* begin
    // defaults
    forwardA = 2'b00;
    forwardB = 2'b00;

    // EX hazard
    if (exmem_regwrite && exmem_rd != 5'd0 && exmem_rd == idex_rs) forwardA = 2'b10;
    if (exmem_regwrite && exmem_rd != 5'd0 && exmem_rd == idex_rt) forwardB = 2'b10;

    // MEM hazard
    if (memwb_regwrite && memwb_rd != 5'd0 && memwb_rd == idex_rs && !(exmem_regwrite && exmem_rd != 5'd0 && exmem_rd == idex_rs))
      forwardA = 2'b01;
    if (memwb_regwrite && memwb_rd != 5'd0 && memwb_rd == idex_rt && !(exmem_regwrite && exmem_rd != 5'd0 && exmem_rd == idex_rt))
      forwardB = 2'b01;
  end
endmodule
