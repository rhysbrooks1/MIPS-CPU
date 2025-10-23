// rtl/core/defines.vh
`ifndef MIPS_DEFINES_VH
`define MIPS_DEFINES_VH

// Opcodes
`define OPC_RTYPE  6'b000000
`define OPC_ADDI   6'b001000
`define OPC_ANDI   6'b001100
`define OPC_ORI    6'b001101
`define OPC_XORI   6'b001110
`define OPC_SLTI   6'b001010
`define OPC_LUI    6'b001111
`define OPC_LW     6'b100011
`define OPC_SW     6'b101011
`define OPC_BEQ    6'b000100
`define OPC_BNE    6'b000101
`define OPC_J      6'b000010
`define OPC_JAL    6'b000011

// Funct (R-type)
`define FUNCT_ADD  6'b100000
`define FUNCT_SUB  6'b100010
`define FUNCT_AND  6'b100100
`define FUNCT_OR   6'b100101
`define FUNCT_XOR  6'b100110
`define FUNCT_NOR  6'b100111
`define FUNCT_SLT  6'b101010
`define FUNCT_SLL  6'b000000
`define FUNCT_SRL  6'b000010
`define FUNCT_SRA  6'b000011
`define FUNCT_JR   6'b001000

// ALU control
`define ALU_ADD    4'b0000
`define ALU_SUB    4'b0001
`define ALU_AND    4'b0010
`define ALU_OR     4'b0011
`define ALU_XOR    4'b0100
`define ALU_NOR    4'b0101
`define ALU_SLT    4'b0110
`define ALU_SLL    4'b1000
`define ALU_SRL    4'b1001
`define ALU_SRA    4'b1010
`define ALU_PASSB  4'b1111

// Imm select
`define IMM_SIGN   2'b00
`define IMM_ZERO   2'b01
`define IMM_LUI    2'b10

`endif
