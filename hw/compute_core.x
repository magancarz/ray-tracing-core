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
import scheduler;

enum ComputeCoreState: u1 {
  IDLE = 0,
  EXECUTE = 1,
}

pub proc ComputeCore {
  dispatch_data_r: chan<common::ComputeCoreDispatch> in;
  all_finished_s: chan<()> out;

  config(dispatch_data_r: chan<common::ComputeCoreDispatch> in,
         all_finished_s: chan<()> out,
         ram_rd_req_s: chan<common::RamReadRequest> out,
         ram_rd_resp_r: chan<common::RamReadResponse> in,
         ram_wr_req_s: chan<common::RamWriteRequest> out,
         ram_wr_resp_r: chan<common::RamWriteResponse> in) {

    let (scheduler_instruction_s, scheduler_instruction_r) =
        chan<common::Instruction>("instruction");

    (dispatch_data_r, all_finished_s)
  }

  init { ComputeCoreState::IDLE }

  next(state: ComputeCoreState) {
    let (tok, dispatch_data) = recv_if(
        join(), execution_data_r, state == ComputeCoreState::IDLE,
        zero!<common::ComputeCoreDispatch>());
    state = ComputeCoreState::EXECUTE;
  }
}
