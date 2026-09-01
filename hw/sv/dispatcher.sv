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

import memory_pkg::*;

typedef enum logic [3:0] {
  IDLE = 0,
  FETCH = 1,
  EXECUTE = 2,
  WAIT = 3,
  WRITEBACK = 4,
} state_e;

module dispatcher (
    input wire clk,
    input wire rst,
    input wire start,
    input isa_pkg::instruction_t instruction_buffer [memory_pkg::INSTRUCTION_BUFFER_SIZE]
);

  reg state_e state;
  reg [31:0] program_counter;
  reg isa_pkg::instruction_t current_instruction;
  reg execute;

  reg [core_pkg::REG_WIDTH:0] registers [core_pkg::REGS_PER_PAGE][core_pkg::THREAD_GROUP_SIZE];

  reg [core_pkg::REG_WIDTH:0] arg_in0 [core_pkg::THREAD_GROUP_SIZE];
  reg [core_pkg::REG_WIDTH:0] arg_in1 [core_pkg::THREAD_GROUP_SIZE];
  reg [core_pkg::REG_WIDTH:0] arg_out [core_pkg::THREAD_GROUP_SIZE];

  reg [core_pkg::REG_WIDTH:0] memory_out [core_pkg::THREAD_GROUP_SIZE];
  reg memory_ready [core_pkg::THREAD_GROUP_SIZE];

  genvar i;
  generate
    for (i = 0; i < core_pkg::THREAD_GROUP_SIZE; ++i) begin
      alu alu (
          .clk (clk),
          .execute (execute),
          .current_instruction (current_instruction),
          .arg_in0 (arg_in0[i]),
          .arg_in1 (arg_in1[i]),
          .arg_out (arg_out[i])
      );
      lsu lsu (
          .clk (clk),
          .execute (execute),
          .current_instruction (current_instruction),
          .memory_addr (arg_in0[i]),
          .memory_out (memory_out[i])
          .memory_ready (memory_ready[i])
      );
    end
  endgenerate

  always @(posedge clk) begin
    execute <= 0;
    if (rst) begin
      state <= state_e::IDLE;
      program_counter <= 0;
    end else begin
      case state
      IDLE: begin
        if (start) begin
          state <= state_e::FETCH;
        end
      end
      FETCH: begin
        state <= state_e::EXECUTE;
        program_counter <= program_counter + 1;
        current_instruction <= instruction_buffer[program_counter];
      end
      EXECUTE: begin
        case current_instruction.op_code
          NOOP: begin
            // Do nothing
          end
          ADD:
          SUB:
          MUL:
          DIV: begin
            state <= state_e::FETCH;
            execute <= 1;
            generate
            for (i = 0; i < core_pkg::THREAD_GROUP_SIZE; ++i) begin
              arg_in0[i] <= registers[i][current_instruction.arg0];
              arg_in1[i] <= registers[i][current_instruction.arg1];
            end
            endgenerate
          end
          LOAD:
          STORE: begin
            state <= state_e::WAIT;
            execute <= 1;
            generate
            for (i = 0; i < core_pkg::THREAD_GROUP_SIZE; ++i) begin
              arg_in0[i] <= registers[i][current_instruction.arg0];
            end
            endgenerate
          end
          WAIT: begin
            if (memory_ready) begin
              state <= state_e::WRITEBACK;
            end
          end
          WRITEBACK: begin
            state <= state_e::FETCH;
            generate
            if (current_instruction.op_code == op_code_e::LOAD) begin
              for (i = 0; i < core_pkg::THREAD_GROUP_SIZE; ++i) begin
                registers[i][current_instruction.arg1] <= memory_out[i];
              end
            end
            endgenerate
          end
          HALT: begin
            state <= state_e::IDLE;
            program_counter <= 0;
          end
        endcase
      end
      endcase
    end
  end

endmodule : alu
