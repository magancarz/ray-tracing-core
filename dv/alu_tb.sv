// Copyright (c) 2026 Mateusz Gancarz

// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:

// The above copyright notice and this permission notice shall be included in all
// copies or substantial portions of the Software.

// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
// SOFTWARE.

module alu_tb;

  import core_pkg::*;
  import isa_pkg::*;

  logic clk = 0;
  always #5 clk = ~clk;

  logic execute = 0;
  isa_pkg::op_code_e instruction = isa_pkg::NOOP;
  logic [core_pkg::REG_WIDTH-1:0] arg_in0 = 0;
  logic [core_pkg::REG_WIDTH-1:0] arg_in1 = 0;
  logic [core_pkg::REG_WIDTH-1:0] arg_out = 0;

  alu dut (
      .clk (clk),
      .execute (execute),
      .instruction (instruction),
      .arg_in0 (arg_in0),
      .arg_in1 (arg_in1),
      .arg_out (arg_out)
  );

  initial begin
    $dumpfile("alu_tb.vcd");
    $dumpvars();
  end

  initial begin

    execute <= 1;

    @(posedge clk);

    instruction <= isa_pkg::ADD;
    arg_in0 <= 5;
    arg_in1 <= 3;
    #1 assert (arg_out == 8) else $error("ADD test case failed!");

    @(posedge clk);

    instruction <= isa_pkg::SUB;
    arg_in0 <= 12;
    arg_in1 <= 5;
    #1 assert (arg_out == 7) else $error("SUB test case failed!");

    @(posedge clk);

    instruction <= isa_pkg::MUL;
    arg_in0 <= 7;
    arg_in1 <= 6;
    #1 assert (arg_out == 42) else $error("MUL test case failed!");

    @(posedge clk);

    instruction <= isa_pkg::DIV;
    arg_in0 <= 27;
    arg_in1 <= 6;
    #1 assert (arg_out == 4) else $error("DIV test case failed!");

    @(posedge clk);

    $finish();
  end

  initial begin
    #1000;
    $error("Timeout waiting for test to complete");
    $fatal(1);
  end

endmodule
