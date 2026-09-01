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

// Direct translation of the Fetcher proc in hw/fetcher.x.
//
// The DSLX proc's single `next()` body performs, per logical iteration:
//   1. if remaining == 0: recv a FetcherDispatch and (re)load current_address/remaining
//   2. send a RAM read request for current_address
//   3. recv the RAM read response
//   4. decode it and send the resulting Instruction
//   5. advance current_address by one word and decrement remaining
// Each channel recv/send becomes an explicit valid/ready handshake here, so
// the single DSLX iteration is expanded into the four-state FSM below.
module fetcher
  import common_pkg::*;
  import isa_pkg::*;
(
    input logic clk,
    input logic rst_n,

    // FetcherDispatch channel (in)
    input  common_pkg::fetcher_dispatch_t dispatch_data,
    input  logic                          dispatch_valid,
    output logic                          dispatch_ready,

    // RAM read request channel (out)
    output common_pkg::ram_read_request_t ram_rd_req_data,
    output logic                          ram_rd_req_valid,
    input  logic                          ram_rd_req_ready,

    // RAM read response channel (in)
    input  common_pkg::ram_read_response_t ram_rd_resp_data,
    input  logic                           ram_rd_resp_valid,
    output logic                           ram_rd_resp_ready,

    // Instruction channel (out)
    output isa_pkg::instruction_t instr_data,
    output logic                  instr_valid,
    input  logic                  instr_ready
);

  typedef enum logic [1:0] {
    S_WAIT_DISPATCH,
    S_SEND_REQ,
    S_WAIT_RESP,
    S_SEND_INSTR
  } state_e;

  state_e                  state_q;
  common_pkg::memory_address_t current_address_q;
  common_pkg::memory_size_t    remaining_q;
  common_pkg::memory_data_t    resp_data_q;

  always_comb begin
    dispatch_ready    = (state_q == S_WAIT_DISPATCH);
    ram_rd_req_valid  = (state_q == S_SEND_REQ);
    ram_rd_req_data   = '{addr: current_address_q, mask: {common_pkg::MEMORY_WORD_SIZE{1'b1}}};
    ram_rd_resp_ready = (state_q == S_WAIT_RESP);
    instr_valid       = (state_q == S_SEND_INSTR);
    instr_data        = isa_pkg::decode_instruction(resp_data_q[31:0]);
  end

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state_q            <= S_WAIT_DISPATCH;
      current_address_q  <= '0;
      remaining_q        <= '0;
      resp_data_q        <= '0;
    end else begin
      unique case (state_q)
        S_WAIT_DISPATCH: begin
          if (dispatch_valid && dispatch_ready) begin
            current_address_q <= dispatch_data.program_code;
            remaining_q       <= dispatch_data.program_size;
            state_q           <= S_SEND_REQ;
          end
        end

        S_SEND_REQ: begin
          if (ram_rd_req_valid && ram_rd_req_ready) begin
            state_q <= S_WAIT_RESP;
          end
        end

        S_WAIT_RESP: begin
          if (ram_rd_resp_valid && ram_rd_resp_ready) begin
            resp_data_q <= ram_rd_resp_data.data;
            state_q     <= S_SEND_INSTR;
          end
        end

        S_SEND_INSTR: begin
          if (instr_valid && instr_ready) begin
            current_address_q <= current_address_q + common_pkg::MEMORY_WORD_SIZE;
            remaining_q       <= remaining_q - common_pkg::memory_size_t'(1);
            state_q           <= (remaining_q == common_pkg::memory_size_t'(1))
                                      ? S_WAIT_DISPATCH
                                      : S_SEND_REQ;
          end
        end

        default: state_q <= S_WAIT_DISPATCH;
      endcase
    end
  end

endmodule : fetcher
