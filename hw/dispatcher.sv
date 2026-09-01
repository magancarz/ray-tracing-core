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

module dispatcher #(
    parameter unsigned INSTRUCTION_BUFFER_SIZE = 32
) (
    input logic clk,
    input logic rst,
    input logic start,
    output logic finished,
    input instruction_t instruction_buffer [INSTRUCTION_BUFFER_SIZE],
    output ram_req_t ram_req,
    input ram_resp_t ram_resp
);

  typedef enum logic [1:0] {
    IDLE = 0,
    FETCH = 1,
    EXECUTE = 2,
    MEMORY_WAIT = 3
  } state_e;

  state_e state;
  logic [31:0] program_counter;
  instruction_t current_instruction;
  logic execute;

  logic [REG_WIDTH-1:0] registers [REGS_PER_PAGE][THREAD_GROUP_SIZE];

  logic [REG_WIDTH-1:0] arg_in0 [THREAD_GROUP_SIZE];
  logic [REG_WIDTH-1:0] arg_in1 [THREAD_GROUP_SIZE];
  logic [REG_WIDTH-1:0] arg_out [THREAD_GROUP_SIZE];

  logic [REG_WIDTH-1:0] memory_addr [THREAD_GROUP_SIZE];
  logic [REG_WIDTH-1:0] memory_data [THREAD_GROUP_SIZE];
  logic [REG_WIDTH-1:0] memory_out [THREAD_GROUP_SIZE];
  logic memory_wait_ready [THREAD_GROUP_SIZE];

  generate
    for (genvar gen_i = 0; gen_i < THREAD_GROUP_SIZE; ++gen_i) begin : gen_alu
      alu alu (
          .clk (clk),
          .execute (execute),
          .instruction (current_instruction.op_code),
          .arg_in0 (arg_in0[gen_i]),
          .arg_in1 (arg_in1[gen_i]),
          .arg_out (arg_out[gen_i])
      );
    end
    for (genvar gen_i = 0; gen_i < THREAD_GROUP_SIZE; ++gen_i) begin : gen_lsu
      lsu lsu (
          .clk (clk),
          .execute (execute),
          .ram_req (ram_req),
          .ram_resp (ram_resp),
          .instruction (current_instruction.op_code),
          .memory_addr (memory_addr[gen_i]),
          .memory_data (memory_data[gen_i]),
          .memory_out (memory_out[gen_i]),
          .memory_wait_ready (memory_wait_ready[gen_i])
      );
    end
  endgenerate

  always @(posedge clk) begin
    // Clear execute command after each clock cycle when a command was issued.
    execute <= 0;

    if (rst) begin
      state <= IDLE;
      program_counter <= 0;
      finished <= 0;
    end else begin
      case (state)
        IDLE: begin
          if (start) begin
            state <= FETCH;
            finished <= 0;
          end
        end
        FETCH: begin
          state <= EXECUTE;
          program_counter <= program_counter + 1;
          current_instruction <= instruction_buffer[program_counter];
        end
        EXECUTE: begin
          case (current_instruction.op_code)
            NOOP: begin
              // Do nothing
            end
            ADD, SUB, MUL, DIV: begin
              state <= FETCH;
              execute <= 1;
              for (int i = 0; i < THREAD_GROUP_SIZE; ++i) begin
                arg_in0[i] <= registers[i][current_instruction.arg1];
                arg_in1[i] <= registers[i][current_instruction.arg2];
                registers[i][current_instruction.arg0] <= arg_out[i];
              end
            end
            LOAD: begin
              state <= MEMORY_WAIT;
              execute <= 1;
              for (int i = 0; i < THREAD_GROUP_SIZE; ++i) begin
                memory_addr[i] <= current_instruction.arg0;
              end
            end
            STORE: begin
              state <= MEMORY_WAIT;
              execute <= 1;
              for (int i = 0; i < THREAD_GROUP_SIZE; ++i) begin
                memory_addr[i] <= current_instruction.arg0;
                memory_data[i] <= registers[i][current_instruction.arg1];
              end
            end
            LITERAL: begin
              state <= FETCH;
              for (int i = 0; i < THREAD_GROUP_SIZE; ++i) begin
                registers[i][current_instruction.arg0] <= current_instruction.arg1;
              end
            end
            HALT: begin
              state <= IDLE;
              program_counter <= 0;
              finished <= 1;
            end
            default: begin
              // Noop
            end
          endcase
        end
        MEMORY_WAIT: begin
          if (memory_wait_ready.and()) begin
            state <= FETCH;
            if (current_instruction.op_code == LOAD) begin
              for (int i = 0; i < THREAD_GROUP_SIZE; ++i) begin
                registers[i][current_instruction.arg1] <= memory_out[i];
              end
            end
          end
        end
      endcase
    end
  end

endmodule
