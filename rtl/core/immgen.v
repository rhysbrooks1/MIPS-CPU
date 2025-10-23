// rtl/core/immgen.v
`include "defines.vh"

module immgen (
  input  wire [15:0] imm16,
  input  wire [1:0]  imm_sel,   // SIGN, ZERO, LUI
  output reg  [31:0] imm32
);
  always @* begin
    case (imm_sel)
      `IMM_SIGN: imm32 = {{16{imm16[15]}}, imm16};
      `IMM_ZERO: imm32 = {16'd0, imm16};
      `IMM_LUI:  imm32 = {imm16, 16'd0};
      default:   imm32 = {{16{imm16[15]}}, imm16};
    endcase
  end
endmodule
