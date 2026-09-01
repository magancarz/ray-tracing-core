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

module dispatcher_tb;

  import core_pkg::*;
  import isa_pkg::*;

  logic clk = 0;
  always #5 clk = ~clk;

  logic rst = 0;
  initial begin
    @(posedge clk);
    rst <= 1;
    @(posedge clk);
    rst <= 0;
  end

  localparam unsigned TEST_INSTRUCTION_BUFFER_SIZE = 4;
  instruction_t instruction_buffer [TEST_INSTRUCTION_BUFFER_SIZE];
  initial begin
      instruction_buffer = '{
          '{op_code: LITERAL, arg0: 1, arg1: 7, arg2: 0},
          '{op_code: LITERAL, arg0: 2, arg1: 6, arg2: 0},
          '{op_code: MUL, arg0: 0, arg1: 1, arg2: 2},
          '{op_code: HALT, arg0: 0, arg1: 0, arg2: 0}
      };
  end

  logic start = 0;
  logic finished = 0;
  ram_req_t ram_req = 0;
  ram_resp_t ram_resp = 0;

  dispatcher #(
      .INSTRUCTION_BUFFER_SIZE (TEST_INSTRUCTION_BUFFER_SIZE)
  ) dut (
      .clk (clk),
      .rst (rst),
      .start (start),
      .finished (finished),
      .instruction_buffer (instruction_buffer),
      .ram_req (ram_req),
      .ram_resp (ram_resp)
  );

  initial begin
    $dumpfile("dispatcher_tb.vcd");
    $dumpvars();
  end

  // Kickstart dispatcher with few instructions and wait for `finished` being
  // signaled after encountering HALT instruction. In the future this test
  // should also contain `STORE` instruction and the result should be checked.
  initial begin
    // Wait for to reset to end and add a one clock cycle offset.
    @(negedge rst);
    @(posedge clk);

    start <= 1;

    @(posedge finished);
    $finish();
  end

  initial begin
    #1000;
    $error("Timeout waiting for test to complete");
    $fatal(1);
  end

endmodule
