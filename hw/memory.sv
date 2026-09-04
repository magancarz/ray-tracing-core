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

import core_pkg::*;

// Shared memory, meant to be instantiated outside of `dispatcher` (by a
// testbench or a future top-level module) so it can be preloaded/inspected
// from outside and, eventually, shared across multiple cores. Reads are
// combinational (register-file style) so a single `dispatcher` MEMORY_WAIT
// cycle is enough to see a LOAD's result; only writes are clocked.
module memory #(
    parameter int MEMORY_SIZE = 256,
    parameter int WORD_WIDTH = 32
) (
    input logic clk,
    input logic valid,
    input logic write,
    input logic [WORD_WIDTH-1:0] addr [THREAD_GROUP_SIZE],
    input logic [WORD_WIDTH-1:0] wdata [THREAD_GROUP_SIZE],
    output logic [WORD_WIDTH-1:0] rdata [THREAD_GROUP_SIZE]
);
  logic [WORD_WIDTH-1:0] mem [MEMORY_SIZE];

  always_comb begin
    for (int i = 0; i < THREAD_GROUP_SIZE; ++i) begin
      rdata[i] = mem[addr[i]];
    end
  end

  always @(posedge clk) begin
    if (valid && write) begin
      for (int i = 0; i < THREAD_GROUP_SIZE; ++i) begin
        mem[addr[i]] <= wdata[i];
      end
    end
  end
endmodule
