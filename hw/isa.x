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

pub enum OpCode : u8 {
    NOOP = 0,
    ADD = 1,
    SUB = 2,
    MUL = 3,
    DIV = 4,
    LOAD = 5,
    STORE = 6,
    CONST = 7,
}

pub struct Instruction { op_code: OpCode, arg0: u8, arg1: u8, arg2: u8 }

pub fn encodeInstruction(instr: Instruction) -> u32 {
    instr.op_code as u32 | (instr.arg0 as u32 << 8) | (instr.arg1 as u32 << 16) |
    (instr.arg2 as u32 << 24)
}

pub fn decodeInstruction(encoded: u32) -> Instruction {
    Instruction {
        op_code: ((encoded & u32:0xF) as u8) as OpCode,
        arg0: ((encoded >> 8) & u32:0xFF) as u8,
        arg1: ((encoded >> 16) & u32:0xFF) as u8,
        arg2: ((encoded >> 24) & u32:0xFF) as u8,
    }
}
