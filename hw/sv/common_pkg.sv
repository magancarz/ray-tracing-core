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

package common_pkg;

  import isa_pkg::*;

  localparam int unsigned MEMORY_WORD_SIZE = 4;
  localparam int unsigned MEMORY_ADDRESS_WIDTH = 32;
  localparam int unsigned MEMORY_DATA_WIDTH = 64;

  typedef logic [MEMORY_ADDRESS_WIDTH-1:0] memory_address_t;
  typedef logic [MEMORY_DATA_WIDTH-1:0] memory_data_t;
  typedef logic [31:0] memory_size_t;

  typedef struct packed {
    logic [31:0] x;
    logic [31:0] y;
    logic [31:0] z;
  } dimensions_t;

  typedef struct packed {
    memory_address_t addr;
    logic [MEMORY_WORD_SIZE-1:0]  mask;
  } ram_read_request_t;

  typedef struct packed {
    memory_data_t data;
  } ram_read_response_t;

  typedef struct packed {
    memory_address_t addr;
    memory_data_t data;
    logic [MEMORY_WORD_SIZE-1:0] mask;
  } ram_write_request_t;

  typedef struct packed {
    dimensions_t dimensions;
    memory_address_t program_code;
    memory_size_t program_size;
  } execution_data_t;

  typedef struct packed {
    dimensions_t dimensions;
    memory_address_t program_code;
    memory_size_t program_size;
  } dispatcher_data_t;

  typedef struct packed {
    dimensions_t offset;
    dimensions_t dimensions;
    memory_address_t program_code;
    memory_size_t program_size;
  } compute_core_dispatch_t;

  typedef struct packed {
    memory_address_t program_code;
    memory_size_t program_size;
  } fetcher_dispatch_t;

  localparam int unsigned INSTRUCTION_BATCH_SIZE = 8;
  typedef instruction_t instruction_batch_t [INSTRUCTION_BATCH_SIZE];

  localparam int unsigned REG_WIDTH = 32;

endpackage : common_pkg
