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

import isa;
import xls.examples.ram;

pub struct Dimensions {
  x: u32,
  y: u32,
  z: u32,
}

pub const MemoryWordSize = u32:4;
pub const MemoryAddressWidth = u32:32;
pub type MemoryAddress = uN[MemoryAddressWidth];
pub const MemoryDataWidth = u32:64;
pub type MemoryData = uN[MemoryDataWidth];
pub type MemorySize = u32;

pub type RamReadRequest = ram::ReadReq<MemoryAddressWidth, MemoryWordSize>;
pub type RamReadResponse = ram::ReadResp<MemoryDataWidth>;
pub type RamWriteRequest = ram::WriteReq<MemoryAddressWidth, MemoryDataWidth,
                                         MemoryWordSize>;
pub type RamWriteResponse = ram::WriteResp;

pub struct ExecutionData {
  dimensions: Dimensions,
  program_code: MemoryAddress,
  program_size: MemorySize,
}

pub struct DispatcherData {
  dimensions: Dimensions,
  program_code: MemoryAddress,
  program_size: MemorySize,
}

pub struct ComputeCoreDispatch {
  offset: Dimensions,
  dimensions: Dimensions,
  program_code: MemoryAddress,
  program_size: MemorySize,
}

pub struct FetcherDispatch {
  program_code: MemoryAddress,
  program_size: MemorySize,
}

pub const InstructionBatchSize = u32:8;
pub type InstructionBatch = isa::Instruction[InstructionBatchSize];
