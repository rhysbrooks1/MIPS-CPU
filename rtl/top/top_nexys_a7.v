// rtl/top/top_nexys_a7.v
// Top for Digilent Nexys A7. Bind pins in your XDC:
//   - CLK100MHZ : 100 MHz clock
//   - BTNC      : center button (reset, active-high)
//   - SW[15:0]  : slide switches
//   - LED[15:0] : user LEDs
module top_nexys_a7 (
  input  wire        CLK100MHZ,
  input  wire        BTNC,
  input  wire [15:0] SW,
  output wire [15:0] LED
);
  wire clk = CLK100MHZ;
  wire rst = BTNC; // synchronous use in lower modules

  // Instruction memory
  wire [31:0] imem_addr, imem_instr;
  imem #(.IMEM_WORDS(4096), .INIT_FILE("mem/program.hex")) U_IMEM (
    .clk(clk),
    .addr(imem_addr),
    .instr(imem_instr)
  );

  // Data memory + MMIO to LEDs/SW
  wire        dmem_read, dmem_write;
  wire [31:0] dmem_addr, dmem_wdata, dmem_rdata;
  dmem #(.DMEM_WORDS(8192)) U_DMEM (
    .clk(clk),
    .mem_read(dmem_read),
    .mem_write(dmem_write),
    .addr(dmem_addr),
    .wdata(dmem_wdata),
    .rdata(dmem_rdata),
    .sw_in(SW),
    .led_out(LED)
  );

  // CPU core
  mips_cpu U_CPU (
    .clk(clk),
    .rst(rst),
    .imem_addr(imem_addr),
    .imem_instr(imem_instr),
    .dmem_read(dmem_read),
    .dmem_write(dmem_write),
    .dmem_addr(dmem_addr),
    .dmem_wdata(dmem_wdata),
    .dmem_rdata(dmem_rdata)
  );
endmodule
