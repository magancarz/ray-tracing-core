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

// Decodes LOAD/STORE into a memory port. Purely combinational: it owns no
// storage itself, so the actual `memory` module can be instantiated outside
// of `dispatcher` and shared by whatever else needs to see it.
module lsu #(
    parameter int WORD_WIDTH = 32
) (
    input logic execute,
    input op_code_e instruction,
    input logic [WORD_WIDTH-1:0] memory_addr [THREAD_GROUP_SIZE],
    input logic [WORD_WIDTH-1:0] store_data [THREAD_GROUP_SIZE],
    output logic [WORD_WIDTH-1:0] load_data [THREAD_GROUP_SIZE],

    // Memory port
    output logic mem_valid,
    output logic mem_write,
    output logic [WORD_WIDTH-1:0] mem_addr [THREAD_GROUP_SIZE],
    output logic [WORD_WIDTH-1:0] mem_wdata [THREAD_GROUP_SIZE],
    input logic [WORD_WIDTH-1:0] mem_rdata [THREAD_GROUP_SIZE]
);
  assign mem_valid = execute && (instruction inside {LOAD, STORE, LOADR, STORER});
  assign mem_write = instruction inside {STORE, STORER};
  assign mem_addr = memory_addr;
  assign mem_wdata = store_data;
  assign load_data = mem_rdata;
endmodule
