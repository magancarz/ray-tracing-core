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

import common_pkg::*;
import isa_pkg::*;

module alu (
    input wire clk,
    input wire execute,
    input isa_pkg::op_code_e instruction,
    input wire [common_pkg::REG_WIDTH:0] arg_in0,
    input wire [common_pkg::REG_WIDTH:0] arg_in1,
    output wire [common_pkg::REG_WIDTH:0] arg_out
);

  reg [common_pkg::REG_WIDTH:0] exec_out;
  assign arg_out = exec_out;

  always @(posedge clk) begin
    if (execute) begin
      case (instruction)
        ADD: begin
          exec_out <= arg_in0 + arg_in1;
        end
        SUB: begin
          exec_out <= arg_in0 - arg_in1;
        end
        MUL: begin
          exec_out <= arg_in0 * arg_in1;
        end
        DIV: begin
          exec_out <= arg_in0 / arg_in1;
        end
        default: begin
          // Noop
        end
      endcase
    end
  end

endmodule : alu
