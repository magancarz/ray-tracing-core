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
import std;

pub const THREADS_PER_CORE = u32:64;
pub const REGISTERS_PER_THREAD = u32:32;
pub type Register = u32;
pub type RegisterFile = Register[REGISTERS_PER_THREAD][THREADS_PER_CORE];

enum ComputeCoreState: u1 {
  IDLE = 0,
  EXECUTE = 1,
}

struct State {
  register_file: RegisterFile,
  instruction_batch: common::InstructionBatch,
  program_counter: u32,
}

pub proc ComputeCore {
  instr_batch_r: chan<common::InstructionBatch> in;

  config(instr_batch_r: chan<common::InstructionBatch> in) {
    (instr_batch_r)
  }

  init { zero!<State>() }

  next(state: State) {
    let current_instr_idx = std::mod_pow2(state.program_counter,
                                          common::InstructionBatchSize);
    let (tok, instr_batch) = recv_if(
        join(), instr_batch_r, current_instr_idx, state.instruction_batch);
    const current_instr = instr_batch[current_instr_idx];
    const for (thread_idx, _) in u32:0..THREADS_PER_CORE {
      match current_instr {
        ADD => {
          update(state.register_file, thread_idx,
                 update(state.register_file[thread_idx], current_instr.arg0,
                        state.register_file[thread_idx][current_instr.arg1] +
                        state.register_file[thread_idx][current_instr.arg2]));
        },
        SUB => {
          update(state.register_file, thread_idx,
                 update(state.register_file[thread_idx], current_instr.arg0,
                        state.register_file[thread_idx][current_instr.arg1] -
                        state.register_file[thread_idx][current_instr.arg2]));
        },
        MUL => {
          update(state.register_file, thread_idx,
                 update(state.register_file[thread_idx], current_instr.arg0,
                        state.register_file[thread_idx][current_instr.arg1] *
                        state.register_file[thread_idx][current_instr.arg2]));
        },
        DIV => {
          update(state.register_file, thread_idx,
                 update(state.register_file[thread_idx], current_instr.arg0,
                        state.register_file[thread_idx][current_instr.arg1] /
                        state.register_file[thread_idx][current_instr.arg2]));
        },
        LOAD => {},
        STORE => {},
        CONST => {}
      };
    } (());

    State {
      program_counter: state.program_counter + u32:1,
      instruction_batch: instr_batch,
      ..state
    }
  }
}
