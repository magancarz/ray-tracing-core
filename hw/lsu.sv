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
import ram_pkg::*;

module lsu (
    input wire clk,
    input wire execute,
    output ram_req_t ram_req,
    input ram_resp_t ram_resp,
    input op_code_e instruction,
    input wire [REG_WIDTH-1:0] memory_addr,
    input wire [REG_WIDTH-1:0] memory_data,
    output wire [REG_WIDTH-1:0] memory_out,
    output wire memory_wait_ready
);

  typedef enum logic {
    IDLE = 0,
    WAIT = 1
  } state_e;

  reg state_e state = state_e::IDLE;

  reg [REG_WIDTH-1:0] exec_memory_out;
  assign memory_out = exec_memory_out;

  reg exec_memory_wait_ready;
  assign memory_wait_ready = exec_memory_wait_ready;

  reg op_code_e current_instruction;
  reg ram_req_t current_ram_req;

  always @(posedge clk) begin
    current_ram_req.valid <= 0;
    exec_memory_wait_ready <= 0;
    case state
      IDLE: begin
        if (execute) begin
          state <= state_e::WAIT;
          current_instruction <= instruction;
          case (instruction.op_code)
            LOAD: begin
              current_ram_req.valid <= 1;
              current_ram_req.write <= 0;
              current_ram_req.addr <= memory_addr;
            end
            STORE: begin
              current_ram_req.valid <= 1;
              current_ram_req.write <= 1;
              current_ram_req.addr <= memory_addr;
              current_ram_req.data <= memory_data;
            end
            default: begin
              // Noop
            end
          endcase
        end
      end
      WAIT: begin
        if (ram_resp.valid) begin
          state <= state_e::IDLE;
          exec_memory_wait_ready <= 1;
          case (current_instruction.op_code)
            LOAD: begin
              exec_memory_out <= ram_resp.rdata;
            end
            default: begin
              // Noop
            end
          endcase
        end
      end
    endcase
  end

endmodule
