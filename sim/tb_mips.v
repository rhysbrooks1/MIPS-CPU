// sim/tb_mips.v
`timescale 1ns/1ps

module tb_mips;
  reg clk = 0;
  reg rst = 1;
  reg [15:0] sw = 16'h0000;
  wire [15:0] led;

  // 100 MHz
  always #5 clk = ~clk;

  // DUT = top
  top_nexys_a7 DUT (
    .CLK100MHZ(clk),
    .BTNC(rst),
    .SW(sw),
    .LED(led)
  );

  initial begin
    $display("Starting...");
    repeat(5) @(posedge clk);
    rst = 1'b1; @(posedge clk);
    rst = 1'b0; // release reset
    repeat(2000) @(posedge clk);
    $display("LED = %h", led);
    $finish;
  end
endmodule
