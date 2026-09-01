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

// Direct translation of the #[test_proc] FetcherTest in hw/fetcher.x: sends a
// single FetcherDispatch for a 4-instruction program at address 0, then, for
// each of the 4 known TEST_INSTRUCTIONS, answers the resulting RAM read
// request with that instruction's encoding and checks the decoded Instruction
// that comes back out of the fetcher.
module fetcher_tb;

  import common_pkg::*;
  import isa_pkg::*;

  localparam isa_pkg::instruction_t TEST_INSTRUCTIONS[4] = '{
      '{op_code: isa_pkg::LOAD, arg0: 8'd0, arg1: 8'h0, arg2: 8'd0},
      '{op_code: isa_pkg::LOAD, arg0: 8'd1, arg1: 8'h4, arg2: 8'd0},
      '{op_code: isa_pkg::ADD, arg0: 8'd2, arg1: 8'd0, arg2: 8'd1},
      '{op_code: isa_pkg::STORE, arg0: 8'h8, arg1: 8'd2, arg2: 8'd0}
  };

  logic clk = 1'b0;
  logic rst_n;

  always #5 clk = ~clk;

  initial begin
    rst_n = 1'b0;
    repeat (3) @(posedge clk);
    rst_n = 1'b1;
  end

  // FetcherDispatch channel
  common_pkg::fetcher_dispatch_t dispatch_data;
  logic                          dispatch_valid;
  logic                          dispatch_ready;

  // RAM read request/response channels (modeled inline below)
  common_pkg::ram_read_request_t  ram_rd_req_data;
  logic                           ram_rd_req_valid;
  logic                           ram_rd_req_ready;
  common_pkg::ram_read_response_t ram_rd_resp_data;
  logic                           ram_rd_resp_valid;
  logic                           ram_rd_resp_ready;

  // Instruction channel
  isa_pkg::instruction_t instr_data;
  logic                  instr_valid;
  logic                  instr_ready;

  fetcher dut (
      .clk              (clk),
      .rst_n            (rst_n),
      .dispatch_data    (dispatch_data),
      .dispatch_valid   (dispatch_valid),
      .dispatch_ready   (dispatch_ready),
      .ram_rd_req_data  (ram_rd_req_data),
      .ram_rd_req_valid (ram_rd_req_valid),
      .ram_rd_req_ready (ram_rd_req_ready),
      .ram_rd_resp_data (ram_rd_resp_data),
      .ram_rd_resp_valid(ram_rd_resp_valid),
      .ram_rd_resp_ready(ram_rd_resp_ready),
      .instr_data       (instr_data),
      .instr_valid      (instr_valid),
      .instr_ready      (instr_ready)
  );

  // The RAM request/response channels and instruction sink are always ready;
  // this fetcher never needs to be back-pressured for the test to complete.
  assign ram_rd_req_ready = 1'b1;
  assign instr_ready      = 1'b1;

  // Dispatch driver: sends exactly one FetcherDispatch for a 4-word program.
  initial begin
    dispatch_valid = 1'b0;
    dispatch_data  = '0;
    wait (rst_n === 1'b1);
    @(posedge clk);
    dispatch_data  = '{program_code: common_pkg::memory_address_t'(0),
                        program_size: common_pkg::memory_size_t'(4)};
    dispatch_valid = 1'b1;
    do begin
      @(posedge clk);
    end while (!dispatch_ready);
    dispatch_valid = 1'b0;
  end

  // Single-outstanding-request RAM model: answers request N with
  // encode_instruction(TEST_INSTRUCTIONS[N]), one cycle after the request is
  // accepted.
  int unsigned              req_count;
  logic                     pending_resp;
  common_pkg::memory_data_t pending_resp_data;

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      req_count    <= '0;
      pending_resp <= 1'b0;
    end else begin
      if (ram_rd_req_valid && ram_rd_req_ready && !pending_resp) begin
        pending_resp_data <=
            common_pkg::memory_data_t'(isa_pkg::encode_instruction(TEST_INSTRUCTIONS[req_count]));
        pending_resp <= 1'b1;
        req_count    <= req_count + 1;
      end else if (pending_resp && ram_rd_resp_ready) begin
        pending_resp <= 1'b0;
      end
    end
  end

  assign ram_rd_resp_valid = pending_resp;
  assign ram_rd_resp_data  = '{data: pending_resp_data};

  // Checker: expects the 4 TEST_INSTRUCTIONS to come back out, in order.
  int unsigned idx;

  initial begin
    idx = 0;
    wait (rst_n === 1'b1);
    forever begin
      @(posedge clk);
      if (instr_valid && instr_ready) begin
        if (instr_data !== TEST_INSTRUCTIONS[idx]) begin
          $error("[fetcher_tb] instruction %0d mismatch: got %p expected %p", idx, instr_data,
                 TEST_INSTRUCTIONS[idx]);
          $fatal(1);
        end
        $display("[fetcher_tb] instruction %0d OK: %p", idx, instr_data);
        idx++;
        if (idx == 4) begin
          $display("[fetcher_tb] PASS: all %0d instructions matched", idx);
          $finish;
        end
      end
    end
  end

  // Watchdog in case the handshake sequence stalls.
  initial begin
    #10000;
    $error("[fetcher_tb] TIMEOUT waiting for test to complete");
    $fatal(1);
  end

endmodule : fetcher_tb
