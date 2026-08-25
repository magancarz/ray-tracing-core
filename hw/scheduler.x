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

import common;
import isa;

pub proc Scheduler {
  instr_r: chan<isa::Instruction> in;

  config(instr_r: chan<isa::Instruction> in) {
    (instr_r)
  }

  init {  }

  next(state: ()) {
    let (tok, instr) = recv(join(), instr_r);
    SchedulerState {
        current_address: state.current_address + common::MemoryWordSize,
        remaining: state.remaining - 1,
    }
  }
}

#[test_proc]
proc SchedulerTest {
  dispatch_s: chan<common::SchedulerDispatch> out;
  ram_rd_req_r: chan<common::RamReadRequest> in;
  ram_rd_resp_s: chan<common::RamReadResponse> out;
  instr_r: chan<isa::Instruction> in;

  terminator: chan<bool> out;

  config(terminator: chan<bool> out) {
    let (dispatch_s, dispatch_r) = chan<common::SchedulerDispatch>("dispatch");

    let (ram_rd_req_s, ram_rd_req_r) =
        chan<common::RamReadRequest>("ram_rd_req");
    let (ram_rd_resp_s, ram_rd_resp_r) =
        chan<common::RamReadResponse>("ram_rd_resp");

    let (instr_s, instr_r) = chan<isa::Instruction>("instruction");

    spawn Scheduler(dispatch_r, ram_rd_req_s, ram_rd_resp_r, instr_s);

    (dispatch_s, ram_rd_req_r, ram_rd_resp_s, instr_r, terminator)
  }

  init {  }

  next(state: ()) {
    const PROGRAM_SIZE = common::MemorySize:4;
    let dispatch = common::SchedulerDispatch {
        program_code: common::MemoryAddress:0x0,
        program_size: PROGRAM_SIZE,
    };
    let tok = send(join(), dispatch_s, dispatch);
    const for (idx, tok) :
        (common::MemorySize, token) in common::MemorySize:0..PROGRAM_SIZE {
        let (tok, ram_rd_req) = recv(tok, ram_rd_req_r);
        trace_fmt!("[SchedulerTest] Received ram_rd_req: {:#x}", ram_rd_req);
        let tok = send(
            tok, ram_rd_resp_s,
            common::RamReadResponse{
                data: isa::encodeInstruction(TEST_INSTRUCTIONS[idx])
                          as common::MemoryData});
        let (tok, instr) = recv(tok, instr_r);
        assert_eq(instr, TEST_INSTRUCTIONS[idx]);
        trace_fmt!("[SchedulerTest] Received instruction: {:#x}", instr);
        tok
    }(tok);
    send(tok, terminator, true);
  }
}
