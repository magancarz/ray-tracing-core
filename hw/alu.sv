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
import isa_pkg::*;

module alu (
    input logic clk,
    input logic execute,
    input op_code_e instruction,
    input logic [REG_WIDTH-1:0] arg_in0,
    input logic [REG_WIDTH-1:0] arg_in1,
    output logic [REG_WIDTH-1:0] arg_out
);

  always_comb begin
    if (execute) begin
      case (instruction)
        ADD: begin
          arg_out <= arg_in0 + arg_in1;
        end
        SUB: begin
          arg_out <= arg_in0 - arg_in1;
        end
        MUL: begin
          arg_out <= arg_in0 * arg_in1;
        end
        DIV: begin
          arg_out <= arg_in0 / arg_in1;
        end
        default: begin
          // Noop
        end
      endcase
    end
  end

endmodule : alu
