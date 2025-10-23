// rtl/mem/dmem.v
// Data memory with simple memory-mapped I/O for Nexys A7:
//   0xFFFF0000: LED write/read (16 LSBs)
//   0xFFFF0004: SWITCH read (16 LSBs)
module dmem #(
  parameter DMEM_WORDS = 8192 // 32 KB
)(
  input  wire        clk,
  input  wire        mem_read,
  input  wire        mem_write,
  input  wire [31:0] addr,        // byte address
  input  wire [31:0] wdata,
  output reg  [31:0] rdata,

  // simple MMIO
  input  wire [15:0] sw_in,
  output reg  [15:0] led_out
);
  localparam IO_BASE = 32'hFFFF_0000;

  (* ram_style = "block" *) reg [31:0] mem [0:DMEM_WORDS-1];

  wire is_io     = (addr[31:16] == 16'hFFFF);
  wire is_led    = is_io && (addr[15:0] == 16'h0000);
  wire is_sw     = is_io && (addr[15:0] == 16'h0004);

  // synchronous read
  always @(posedge clk) begin
    if (!is_io && mem_read)
      rdata <= mem[addr[31:2]];
    else if (is_led && mem_read)
      rdata <= {16'd0, led_out};
    else if (is_sw && mem_read)
      rdata <= {16'd0, sw_in};
    else
      rdata <= 32'd0;
  end

  // synchronous write
  always @(posedge clk) begin
    if (!is_io && mem_write) begin
      mem[addr[31:2]] <= wdata;
    end else if (is_led && mem_write) begin
      led_out <= wdata[15:0];
    end
  end
endmodule
