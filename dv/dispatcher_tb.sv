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

module dispatcher_tb;

  import core_pkg::*;
  import isa_pkg::*;

  logic clk = 0;
  always #5 clk = ~clk;

  logic rst = 0;
  initial begin
    @(posedge clk);
    rst <= 1;
    @(posedge clk);
    rst <= 0;
  end

  localparam unsigned TEST_MEMORY_SIZE = 64;

  logic mem_valid;
  logic mem_write;
  logic [31:0] mem_addr [THREAD_GROUP_SIZE];
  logic [31:0] mem_wdata [THREAD_GROUP_SIZE];
  logic [31:0] mem_rdata [THREAD_GROUP_SIZE];

  // `memory` is instantiated here, outside of `dispatcher`, so the testbench
  // can preload it before the run and inspect it afterwards.
  memory #(
      .MEMORY_SIZE (TEST_MEMORY_SIZE)
  ) mem (
      .clk (clk),
      .valid (mem_valid),
      .write (mem_write),
      .addr (mem_addr),
      .wdata (mem_wdata),
      .rdata (mem_rdata)
  );

  initial begin
    // Addresses 0..31: source data for the LANE_ID/LOADR/STORER (indirect,
    // per-lane) test below. Addresses 40/42: source/destination for the
    // plain direct-addressed LOAD/STORE test, kept out of the 0..31 range
    // so the two tests don't clobber each other.
    for (int i = 0; i < THREAD_GROUP_SIZE; ++i) begin
      mem.mem[i] = 100 + i;
    end
    mem.mem[40] = 7;
  end

  localparam unsigned TEST_INSTRUCTION_BUFFER_SIZE = 6;
  instruction_t instruction_buffer [TEST_INSTRUCTION_BUFFER_SIZE];
  initial begin
      instruction_buffer = '{
          // Each lane gathers memory[lane_id] into r1, then scatters its own
          // lane_id back out to memory[lane_id] — if indirect addressing
          // were broken (e.g. every lane computing the same address instead
          // of a per-lane one), this would clobber most of memory[0..31]
          // with one lane's value instead of leaving a distinct value per
          // address.
          '{op_code: LANE_ID, arg0: 0, arg1: 0, arg2: 0},  // r0 = lane_id
          '{op_code: LOADR, arg0: 0, arg1: 1, arg2: 0},  // r1 = memory[r0]
          '{op_code: STORER, arg0: 0, arg1: 0, arg2: 0},  // memory[r0] = r0
          // Plain direct-addressed LOAD/STORE round trip.
          '{op_code: LOAD, arg0: 40, arg1: 2, arg2: 0},
          '{op_code: STORE, arg0: 42, arg1: 2, arg2: 0},
          '{op_code: HALT, arg0: 0, arg1: 0, arg2: 0}
      };
  end

  logic start = 0;
  logic finished = 0;

  dispatcher #(
      .INSTRUCTION_BUFFER_SIZE (TEST_INSTRUCTION_BUFFER_SIZE)
  ) dut (
      .clk (clk),
      .rst (rst),
      .start (start),
      .finished (finished),
      .mem_valid (mem_valid),
      .mem_write (mem_write),
      .mem_addr (mem_addr),
      .mem_wdata (mem_wdata),
      .mem_rdata (mem_rdata),
      .instruction_buffer (instruction_buffer)
  );

  initial begin
    $dumpfile("dispatcher_tb.vcd");
    $dumpvars();
  end

  // Kickstart dispatcher and wait for `finished` after HALT, then check both
  // the indirect (LANE_ID/LOADR/STORER) and direct (LOAD/STORE) memory paths
  // landed correctly in the externally-instantiated `memory` module.
  initial begin
    // Wait for to reset to end and add a one clock cycle offset.
    @(negedge rst);
    @(posedge clk);

    start <= 1;

    @(posedge finished);

    // Each lane's r1 should hold *its own* gathered value (100 + lane_id),
    // not some other lane's — proof LOADR used a genuinely per-lane address.
    if (dut.registers[0][1] !== 100) begin
      $error("Expected lane 0 r1 == 100 after LOADR, got %0d", dut.registers[0][1]);
      $fatal(1);
    end
    if (dut.registers[15][1] !== 115) begin
      $error("Expected lane 15 r1 == 115 after LOADR, got %0d", dut.registers[15][1]);
      $fatal(1);
    end
    if (dut.registers[31][1] !== 131) begin
      $error("Expected lane 31 r1 == 131 after LOADR, got %0d", dut.registers[31][1]);
      $fatal(1);
    end

    // Each address 0..31 should hold its own lane_id — proof STORER scattered
    // to distinct addresses instead of aliasing them all onto one.
    if (mem.mem[0] !== 0) begin
      $error("Expected memory[0] == 0 after STORER, got %0d", mem.mem[0]);
      $fatal(1);
    end
    if (mem.mem[15] !== 15) begin
      $error("Expected memory[15] == 15 after STORER, got %0d", mem.mem[15]);
      $fatal(1);
    end
    if (mem.mem[31] !== 31) begin
      $error("Expected memory[31] == 31 after STORER, got %0d", mem.mem[31]);
      $fatal(1);
    end

    if (mem.mem[42] !== 7) begin
      $error("Expected memory[42] == 7 after LOAD/STORE round trip, got %0d", mem.mem[42]);
      $fatal(1);
    end
    $finish();
  end

  initial begin
    #1000;
    $error("Timeout waiting for test to complete");
    $fatal(1);
  end

endmodule
