# gpu

SystemVerilog RTL for a small GPU-style compute core, simulated and tested with
Verilator under Bazel.

## Layout

| path  | contents |
|-------|----------|
| `hw/` | RTL: packages (`*_pkg.sv`) and modules (`alu`, `lsu`, `dispatcher`, ...) |
| `dv/` | testbenches (`*_tb.sv`) |
| `bazel/verilator/` | the Verilator/Bazel rules — see its [README](bazel/verilator/README.md) |

## Building & testing

```sh
bazel test //...            # verilate + run every testbench
bazel test //dv:alu_tb      # a single testbench
bazel run  //dv:alu_sim     # run a simulation directly (VCD in the cwd)
bazel build //hw:alu_lint   # lint gate (verilator --lint-only -Wall)
```

Testbenches with `trace = True` write a VCD; after `bazel test` it is under
`bazel-testlogs/<pkg>/<name>/test.outputs/`. See
`bazel/verilator/README.md` for details.

Verilator is picked up from the host: set `$VERILATOR_ROOT` or put `verilator`
on `$PATH`. See `bazel/verilator/README.md` for the full prerequisites and rule
reference.
