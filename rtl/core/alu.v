// rtl/core/alu.v
`include "defines.vh"

module alu (
  input  wire [31:0] a,
  input  wire [31:0] b,
  input  wire [4:0]  shamt,
  input  wire [3:0]  alu_ctrl,
  output reg  [31:0] y,
  output wire        zero
);
  assign zero = (a == b);

  always @* begin
    case (alu_ctrl)
      `ALU_ADD:  y = a + b;
      `ALU_SUB:  y = a - b;
      `ALU_AND:  y = a & b;
      `ALU_OR:   y = a | b;
      `ALU_XOR:  y = a ^ b;
      `ALU_NOR:  y = ~(a | b);
      `ALU_SLT:  y = ($signed(a) < $signed(b)) ? 32'd1 : 32'd0;
      `ALU_SLL:  y = b << shamt;
      `ALU_SRL:  y = b >> shamt;
      `ALU_SRA:  y = $signed(b) >>> shamt;
      `ALU_PASSB:y = b;
      default:   y = 32'hDEAD_BEEF;
    endcase
  end

endmodule
