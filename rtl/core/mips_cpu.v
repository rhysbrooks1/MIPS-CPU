// rtl/core/mips_cpu.v
`include "defines.vh"

module mips_cpu (
  input  wire        clk,
  input  wire        rst,        // active-high synchronous reset

  // Instruction memory
  output wire [31:0] imem_addr,
  input  wire [31:0] imem_instr,

  // Data memory
  output wire        dmem_read,
  output wire        dmem_write,
  output wire [31:0] dmem_addr,
  output wire [31:0] dmem_wdata,
  input  wire [31:0] dmem_rdata
);
  // ========= IF stage =========
  reg  [31:0] pc;
  wire [31:0] pc_plus4_if = pc + 32'd4;

  // Next PC selection (from ID/EX decisions)
  reg  [31:0] pc_next;

  // IF/ID pipeline reg
  reg  [31:0] ifid_pc4, ifid_instr;

  // ========= ID stage =========
  wire [5:0]  id_opcode = ifid_instr[31:26];
  wire [4:0]  id_rs     = ifid_instr[25:21];
  wire [4:0]  id_rt     = ifid_instr[20:16];
  wire [4:0]  id_rd     = ifid_instr[15:11];
  wire [4:0]  id_shamt  = ifid_instr[10:6];
  wire [5:0]  id_funct  = ifid_instr[5:0];
  wire [15:0] id_imm16  = ifid_instr[15:0];

  wire [1:0]  c_reg_dst, c_mem_to_reg, c_imm_sel;
  wire        c_alu_src, c_reg_write, c_mem_read, c_mem_write, c_branch_eq, c_branch_ne, c_jump, c_jal, c_jr;
  wire [3:0]  c_alu_ctrl;

  control CU(
    .opcode(id_opcode), .funct(id_funct),
    .reg_dst(c_reg_dst), .alu_src(c_alu_src), .mem_to_reg(c_mem_to_reg),
    .reg_write(c_reg_write), .mem_read(c_mem_read), .mem_write(c_mem_write),
    .branch_eq(c_branch_eq), .branch_ne(c_branch_ne),
    .jump(c_jump), .jal(c_jal), .jr(c_jr),
    .imm_sel(c_imm_sel), .alu_ctrl(c_alu_ctrl)
  );

  // Regfile
  wire [31:0] rf_rd1, rf_rd2;
  reg         wb_regwrite;
  reg  [4:0]  wb_rd;
  reg  [31:0] wb_wd;

  regfile RF (
    .clk(clk), .we(wb_regwrite),
    .ra1(id_rs), .ra2(id_rt),
    .wa(wb_rd), .wd(wb_wd),
    .rd1(rf_rd1), .rd2(rf_rd2)
  );

  // Immediate
  wire [31:0] id_imm32;
  immgen IMM(.imm16(id_imm16), .imm_sel(c_imm_sel), .imm32(id_imm32));

  // Jump target (ID stage)
  wire [31:0] id_jump_target = { ifid_pc4[31:28], ifid_instr[25:0], 2'b00 };

  // Tell hazard unit which source regs are used in ID
  wire id_uses_rs = (id_opcode == `OPC_BEQ) | (id_opcode == `OPC_BNE) |
                    (id_opcode == `OPC_SW ) | (id_opcode == `OPC_LW ) |
                    (id_opcode == `OPC_ADDI) | (id_opcode == `OPC_ANDI) |
                    (id_opcode == `OPC_ORI ) | (id_opcode == `OPC_XORI) |
                    (id_opcode == `OPC_SLTI) | (id_opcode == `OPC_RTYPE) |
                    (c_jr);
  wire id_uses_rt = (id_opcode == `OPC_BEQ) | (id_opcode == `OPC_BNE) |
                    (id_opcode == `OPC_SW ) | (id_opcode == `OPC_RTYPE);

  // ========= ID/EX pipeline reg =========
  reg  [31:0] idex_pc4, idex_rd1, idex_rd2, idex_imm32;
  reg  [4:0]  idex_rs, idex_rt, idex_rd, idex_shamt;
  reg  [1:0]  idex_reg_dst, idex_mem_to_reg;
  reg         idex_alu_src, idex_reg_write, idex_mem_read, idex_mem_write, idex_branch_eq, idex_branch_ne, idex_jr;
  reg  [3:0]  idex_alu_ctrl;

  // ========= EX stage =========
  // Forwarding
  wire [1:0] fwdA, fwdB;
  forwarding_unit FWD (
    .exmem_regwrite(exmem_reg_write),
    .exmem_rd(exmem_wreg),
    .memwb_regwrite(memwb_reg_write),
    .memwb_rd(memwb_wreg),
    .idex_rs(idex_rs),
    .idex_rt(idex_rt),
    .forwardA(fwdA),
    .forwardB(fwdB)
  );

  // Forwarded operands
  reg  [31:0] ex_op_a_raw, ex_op_b_raw;
  always @* begin
    // A
    case (fwdA)
      2'b10: ex_op_a_raw = exmem_alu_y;
      2'b01: ex_op_a_raw = wb_result_mux;
      default: ex_op_a_raw = idex_rd1;
    endcase
    // B
    case (fwdB)
      2'b10: ex_op_b_raw = exmem_alu_y;
      2'b01: ex_op_b_raw = wb_result_mux;
      default: ex_op_b_raw = idex_rd2;
    endcase
  end

  wire [31:0] ex_op_b = idex_alu_src ? idex_imm32 : ex_op_b_raw;

  // ALU
  wire [31:0] ex_alu_y;
  wire        ex_zero;
  alu ALU(
    .a(ex_op_a_raw), .b(ex_op_b),
    .shamt(idex_shamt[4:0]),
    .alu_ctrl(idex_alu_ctrl),
    .y(ex_alu_y),
    .zero(ex_zero)
  );

  // Branch compare (use forwarded raw A/B, independent of ALU op)
  wire branch_taken = (idex_branch_eq && (ex_op_a_raw == ex_op_b_raw)) ||
                      (idex_branch_ne && (ex_op_a_raw != ex_op_b_raw));

  // Branch target
  wire [31:0] ex_branch_target = idex_pc4 + { {14{idex_imm32[15]}}, idex_imm32[15:0], 2'b00 };

  // JR target
  wire [31:0] ex_jr_target = ex_op_a_raw;

  // Destination register select
  wire [4:0] ex_wreg_sel = (idex_reg_dst == 2'b01) ? idex_rd :
                           (idex_reg_dst == 2'b10) ? 5'd31 : idex_rt;

  // ========= EX/MEM pipeline reg =========
  reg  [31:0] exmem_branch_target, exmem_alu_y, exmem_wdata;
  reg  [4:0]  exmem_wreg;
  reg         exmem_branch_taken, exmem_mem_read, exmem_mem_write, exmem_reg_write;
  reg  [1:0]  exmem_mem_to_reg;
  reg         exmem_jr;
  reg  [31:0] exmem_jr_target;

  // ========= MEM stage =========
  assign dmem_read  = exmem_mem_read;
  assign dmem_write = exmem_mem_write;
  assign dmem_addr  = exmem_alu_y;
  assign dmem_wdata = exmem_wdata;

  // ========= MEM/WB pipeline reg =========
  reg  [31:0] memwb_mem_rdata, memwb_alu_y, memwb_pc4;
  reg  [4:0]  memwb_wreg;
  reg         memwb_reg_write;
  reg  [1:0]  memwb_mem_to_reg;

  // ========= WB stage =========
  wire [31:0] wb_result_mux = (memwb_mem_to_reg == 2'b01) ? memwb_mem_rdata :
                              (memwb_mem_to_reg == 2'b10) ? memwb_pc4 :
                                                            memwb_alu_y;

  // ========= Hazard detection & pipeline control =========
  wire stall, flush_idex;
  hazard_unit HZ (
    .idex_memread(idex_mem_read),
    .idex_rt(idex_rt),
    .ifid_rs(id_rs),
    .ifid_rt(id_rt),
    .id_uses_rs(id_uses_rs),
    .id_uses_rt(id_uses_rt),
    .stall(stall),
    .flush_idex(flush_idex)
  );

  // Flush on control transfer
  wire flush_ifid_on_jump = c_jump | c_jal;          // decided in ID
  wire flush_on_ex_ctrl   = (exmem_branch_taken | exmem_jr); // decided in EX->MEM boundary

  // ========= PC update =========
  assign imem_addr = pc;

  always @* begin
    // Default: sequential
    pc_next = pc_plus4_if;

    // Priority: J/JAL from ID, then JR from EX, then branch from EX
    if (flush_ifid_on_jump) begin
      pc_next = id_jump_target;
    end else if (exmem_jr) begin
      pc_next = exmem_jr_target;
    end else if (exmem_branch_taken) begin
      pc_next = exmem_branch_target;
    end
  end

  // ========= Sequential logic =========
  // PC and IF/ID
  always @(posedge clk) begin
    if (rst) begin
      pc         <= 32'd0;
      ifid_pc4   <= 32'd0;
      ifid_instr <= 32'd0; // NOP
    end else begin
      if (!stall) begin
        pc <= pc_next;
      end
      if (flush_ifid_on_jump || flush_on_ex_ctrl) begin
        ifid_pc4   <= 32'd0;
        ifid_instr <= 32'd0; // inject NOP
      end else if (!stall) begin
        ifid_pc4   <= pc_plus4_if;
        ifid_instr <= imem_instr;
      end
    end
  end

  // ID/EX
  always @(posedge clk) begin
    if (rst) begin
      idex_pc4        <= 0; idex_rd1 <= 0; idex_rd2 <= 0; idex_imm32 <= 0;
      idex_rs         <= 0; idex_rt  <= 0; idex_rd  <= 0; idex_shamt <= 0;
      idex_reg_dst    <= 0; idex_mem_to_reg <= 0; idex_alu_src <= 0;
      idex_reg_write  <= 0; idex_mem_read   <= 0; idex_mem_write <= 0;
      idex_branch_eq  <= 0; idex_branch_ne  <= 0; idex_jr <= 0;
      idex_alu_ctrl   <= `ALU_ADD;
    end else begin
      if (flush_idex || flush_on_ex_ctrl) begin
        // bubble
        idex_reg_write <= 0; idex_mem_read <= 0; idex_mem_write <= 0;
        idex_branch_eq <= 0; idex_branch_ne <= 0; idex_jr <= 0;
        idex_mem_to_reg<= 0; idex_reg_dst <= 0; idex_alu_src <= 0;
        idex_alu_ctrl  <= `ALU_ADD;
        idex_pc4 <= 0; idex_rd1 <= 0; idex_rd2 <= 0; idex_imm32 <= 0;
        idex_rs  <= 0; idex_rt  <= 0; idex_rd  <= 0; idex_shamt <= 0;
      end else if (!stall) begin
        idex_pc4        <= ifid_pc4;
        idex_rd1        <= rf_rd1;
        idex_rd2        <= rf_rd2;
        idex_imm32      <= id_imm32;
        idex_rs         <= id_rs;
        idex_rt         <= id_rt;
        idex_rd         <= id_rd;
        idex_shamt      <= id_shamt;
        idex_reg_dst    <= c_reg_dst;
        idex_mem_to_reg <= c_mem_to_reg;
        idex_alu_src    <= c_alu_src;
        idex_reg_write  <= c_reg_write;
        idex_mem_read   <= c_mem_read;
        idex_mem_write  <= c_mem_write;
        idex_branch_eq  <= c_branch_eq;
        idex_branch_ne  <= c_branch_ne;
        idex_jr         <= c_jr;
        idex_alu_ctrl   <= c_alu_ctrl;
      end
    end
  end

  // EX/MEM
  always @(posedge clk) begin
    if (rst) begin
      exmem_branch_target <= 0; exmem_alu_y <= 0; exmem_wdata <= 0;
      exmem_wreg <= 0; exmem_branch_taken <= 0; exmem_mem_read <= 0;
      exmem_mem_write <= 0; exmem_reg_write <= 0; exmem_mem_to_reg <= 0;
      exmem_jr <= 0; exmem_jr_target <= 0;
    end else begin
      exmem_branch_target <= ex_branch_target;
      exmem_alu_y         <= ex_alu_y;
      // store uses forwarded B (ex_op_b_raw) even if ALUSrc=1 for address
      exmem_wdata         <= ex_op_b_raw;
      exmem_wreg          <= ex_wreg_sel;
      exmem_branch_taken  <= branch_taken;
      exmem_mem_read      <= idex_mem_read;
      exmem_mem_write     <= idex_mem_write;
      exmem_reg_write     <= idex_reg_write;
      exmem_mem_to_reg    <= idex_mem_to_reg;
      exmem_jr            <= idex_jr;
      exmem_jr_target     <= ex_jr_target;
    end
  end

  // MEM/WB
  always @(posedge clk) begin
    if (rst) begin
      memwb_mem_rdata <= 0; memwb_alu_y <= 0; memwb_pc4 <= 0;
      memwb_wreg <= 0; memwb_reg_write <= 0; memwb_mem_to_reg <= 0;
    end else begin
      memwb_mem_rdata <= dmem_rdata;
      memwb_alu_y     <= exmem_alu_y;
      memwb_pc4       <= idex_pc4; // See note about JAL timing
      memwb_wreg      <= exmem_wreg;
      memwb_reg_write <= exmem_reg_write;
      memwb_mem_to_reg<= exmem_mem_to_reg;
    end
  end

  // WB
  always @(posedge clk) begin
    if (rst) begin
      wb_regwrite <= 1'b0;
      wb_rd       <= 5'd0;
      wb_wd       <= 32'd0;
    end else begin
      wb_regwrite <= memwb_reg_write;
      wb_rd       <= memwb_wreg;
      wb_wd       <= wb_result_mux;
    end
  end

endmodule
