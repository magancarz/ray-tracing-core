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

proc DeviceControlRegister {
  execution_data_r: chan<common::ExecutionData> in;
  execution_finished_s: chan<()> out;

  dispatcher_data_s: chan<common::DispatcherData> in;
  dispatcher_finished_r: chan<()> in;

  config(execution_data: chan<common::ExecutionData> in,
         execution_finished_s: chan<()> out,
         ram_rd_req_s: chan<common::RamReadRequest> out,
         ram_rd_resp_r: chan<common::RamReadResponse> in,
         ram_wr_req_s: chan<common::RamWriteRequest> out,
         ram_wr_resp_r: chan<common::RamWriteResponse> in) {
    let (dispatcher_data_s, dispatcher_data_r) =
        chan<common::DispatcherData>("dispatcher_data");
    let (dispatcher_finished_s, dispatcher_finished_r) =
        chan<()>("all_finished");

    spawn Dispatcher(dispatcher_data_r, dispatcher_finished_s);

    (
      execution_data_r, execution_finished_s,
      dispatcher_data_s, dispatcher_finished_r
    )
  }

  init {  }

  next(state: ()) {
    let (tok, execution_data) = recv(join(), execution_data_r);
    let dispatcher_data = DispatcherData{
        dimensions: execution_data.dimensions,
        program_code: execution_data.program_code,
        program_size: execution_data.program_size};
    let tok = send(tok, dispatcher_data_s, dispatcher_data);
    let (tok, _finished) = recv(tok, dispatcher_finished_r);
    send(tok, execution_finished_s, ());
  }
}
