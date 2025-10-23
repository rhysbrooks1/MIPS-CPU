// rtl/mem/imem.v
// Synchronous BRAM-based instruction memory
module imem #(
  parameter IMEM_WORDS = 4096,         // 16 KB
  parameter INIT_FILE  = "mem/program.hex"
)(
  input  wire        clk,
  input  wire [31:0] addr,             // byte address
  output reg  [31:0] instr
);
  (* ram_style = "block" *) reg [31:0] mem [0:IMEM_WORDS-1];

  initial begin
    $readmemh(INIT_FILE, mem);
  end

  always @(posedge clk) begin
    instr <= mem[addr[31:2]]; // word aligned
  end
endmodule
