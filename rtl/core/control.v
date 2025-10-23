// rtl/core/control.v
`include "defines.vh"

module control (
  input  wire [5:0]  opcode,
  input  wire [5:0]  funct,
  output reg  [1:0]  reg_dst,     // 00->rt, 01->rd, 10->$31
  output reg         alu_src,     // 0->regB, 1->imm
  output reg  [1:0]  mem_to_reg,  // 00->ALU, 01->MEM, 10->PC+4
  output reg         reg_write,
  output reg         mem_read,
  output reg         mem_write,
  output reg         branch_eq,
  output reg         branch_ne,
  output reg         jump,
  output reg         jal,
  output reg         jr,
  output reg  [1:0]  imm_sel,     // SIGN/ZERO/LUI
  output reg  [3:0]  alu_ctrl
);
  always @* begin
    // safe defaults (NOP)
    reg_dst    = 2'b00;
    alu_src    = 1'b0;
    mem_to_reg = 2'b00;
    reg_write  = 1'b0;
    mem_read   = 1'b0;
    mem_write  = 1'b0;
    branch_eq  = 1'b0;
    branch_ne  = 1'b0;
    jump       = 1'b0;
    jal        = 1'b0;
    jr         = 1'b0;
    imm_sel    = `IMM_SIGN;
    alu_ctrl   = `ALU_ADD;

    case (opcode)
      `OPC_RTYPE: begin
        reg_dst   = 2'b01;  // rd
        reg_write = 1'b1;
        alu_src   = 1'b0;
        case (funct)
          `FUNCT_ADD: alu_ctrl = `ALU_ADD;
          `FUNCT_SUB: alu_ctrl = `ALU_SUB;
          `FUNCT_AND: alu_ctrl = `ALU_AND;
          `FUNCT_OR : alu_ctrl = `ALU_OR;
          `FUNCT_XOR: alu_ctrl = `ALU_XOR;
          `FUNCT_NOR: alu_ctrl = `ALU_NOR;
          `FUNCT_SLT: alu_ctrl = `ALU_SLT;
          `FUNCT_SLL: alu_ctrl = `ALU_SLL;
          `FUNCT_SRL: alu_ctrl = `ALU_SRL;
          `FUNCT_SRA: alu_ctrl = `ALU_SRA;
          `FUNCT_JR : begin
            reg_write = 1'b0;
            jr        = 1'b1;
          end
          default: ;
        endcase
      end
      `OPC_ADDI: begin
        reg_dst    = 2'b00; // rt
        alu_src    = 1'b1;
        reg_write  = 1'b1;
        imm_sel    = `IMM_SIGN;
        alu_ctrl   = `ALU_ADD;
      end
      `OPC_ANDI: begin
        reg_dst    = 2'b00;
        alu_src    = 1'b1;
        reg_write  = 1'b1;
        imm_sel    = `IMM_ZERO;
        alu_ctrl   = `ALU_AND;
      end
      `OPC_ORI: begin
        reg_dst    = 2'b00;
        alu_src    = 1'b1;
        reg_write  = 1'b1;
        imm_sel    = `IMM_ZERO;
        alu_ctrl   = `ALU_OR;
      end
      `OPC_XORI: begin
        reg_dst    = 2'b00;
        alu_src    = 1'b1;
        reg_write  = 1'b1;
        imm_sel    = `IMM_ZERO;
        alu_ctrl   = `ALU_XOR;
      end
      `OPC_SLTI: begin
        reg_dst    = 2'b00;
        alu_src    = 1'b1;
        reg_write  = 1'b1;
        imm_sel    = `IMM_SIGN;
        alu_ctrl   = `ALU_SLT;
      end
      `OPC_LUI: begin
        reg_dst    = 2'b00;
        alu_src    = 1'b1;
        reg_write  = 1'b1;
        imm_sel    = `IMM_LUI;
        alu_ctrl   = `ALU_PASSB;
      end
      `OPC_LW: begin
        reg_dst    = 2'b00;
        alu_src    = 1'b1;  // base + offset
        mem_to_reg = 2'b01; // from MEM
        reg_write  = 1'b1;
        mem_read   = 1'b1;
        imm_sel    = `IMM_SIGN;
        alu_ctrl   = `ALU_ADD;
      end
      `OPC_SW: begin
        alu_src   = 1'b1;
        mem_write = 1'b1;
        imm_sel   = `IMM_SIGN;
        alu_ctrl  = `ALU_ADD;
      end
      `OPC_BEQ: begin
        branch_eq = 1'b1;
        alu_ctrl  = `ALU_SUB; // optional (not strictly needed)
      end
      `OPC_BNE: begin
        branch_ne = 1'b1;
        alu_ctrl  = `ALU_SUB;
      end
      `OPC_J: begin
        jump = 1'b1;
      end
      `OPC_JAL: begin
        jump       = 1'b1;
        jal        = 1'b1;
        reg_dst    = 2'b10; // $31
        mem_to_reg = 2'b10; // PC+4
        reg_write  = 1'b1;
      end
      default: ;
    endcase
  end
endmodule
