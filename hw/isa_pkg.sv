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

package isa_pkg;

  typedef enum logic [31:0] {
    NOOP = 0,
    ADD = 1,  // reg[arg0] = reg[arg1] + reg[arg2]
    SUB = 2,  // reg[arg0] = reg[arg1] - reg[arg2]
    MUL = 3,  // reg[arg0] = reg[arg1] * reg[arg2]
    DIV = 4,  // reg[arg0] = reg[arg1] / reg[arg2]
    LOAD = 5,  // reg[arg1] = memory[arg0]
    STORE = 6,  // memory[arg0] = reg[arg1]
    LITERAL = 7,  // reg[arg0] = arg1
    HALT = 8,  // Stops the execution and returns.
    LANE_ID = 9,  // reg[arg0] = this lane's index (0..THREAD_GROUP_SIZE-1)
    LOADR = 10,  // reg[arg1] = memory[reg[arg0]] (indirect, per-lane address)
    STORER = 11  // memory[reg[arg0]] = reg[arg1] (indirect, per-lane address)
  } op_code_e;

  typedef struct packed {
    op_code_e op_code;
    logic [31:0] arg0;
    logic [31:0] arg1;
    logic [31:0] arg2;
  } instruction_t;

endpackage : isa_pkg
