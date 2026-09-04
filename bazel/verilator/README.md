# Verilator rules for Bazel

Small, dependency-free Starlark rules that drive [Verilator](https://verilator.org)
for SystemVerilog simulation and testing.

## Prerequisites

- `bazel` (this repo is tested with 9.x; bzlmod is used).
- A host Verilator install. It is discovered at fetch time via:
  1. `$VERILATOR_ROOT`, if set; otherwise
  2. `verilator` on `$PATH` (its `--getenv VERILATOR_ROOT` is queried).
- `perl`, `python3`, `make` and a C++ compiler (`g++`/`clang++`) on `PATH` —
  Verilator's generated build shells out to them. The default Bazel linux
  sandbox exposes `/usr/bin`, which is enough. If your toolchain lives
  elsewhere, add `build --spawn_strategy=local` to `.bazelrc`.

The install is exposed as the external repo `@verilator` (headers copied in,
driver binaries symlinked) by the module extension in `extensions.bzl`.

## Rules

Load them with:

```starlark
load("//bazel/verilator:defs.bzl", "sv_library", "verilator_binary", "verilator_test", "verilator_lint")
```

### `sv_library(name, srcs, deps)`

Groups `.sv`/`.svh`/`.v`/`.vh` sources and propagates them (plus their include
directories) to dependents through the `SvInfo` provider. No compilation
happens here — it is the unit of reuse for packages and modules.

```starlark
sv_library(name = "isa_pkg", srcs = ["isa_pkg.sv"])
sv_library(name = "alu", srcs = ["alu.sv"], deps = [":isa_pkg", ":core_pkg"])
```

Dependencies are emitted to Verilator before dependents, so packages always
precede the modules that import them.

### `verilator_test(name, top, srcs, deps, ...)`

Verilates `top` together with all transitive sources into a simulation binary
and registers it as a test. `bazel test` runs the simulation; a failed
`assert`, `$error`, `$fatal` or `$stop` makes the sim exit non-zero and the
test fail.

```starlark
verilator_test(
    name = "alu_tb",
    top = "alu_tb",
    srcs = ["alu_tb.sv"],
    deps = ["//hw:alu"],
    size = "small",
)
```

Attributes:

| attr     | default | meaning |
|----------|---------|---------|
| `top`    | —       | top module (usually the testbench) |
| `srcs`   | `[]`    | sources owned by this target (the testbench) |
| `deps`   | `[]`    | `sv_library` targets to pull in |
| `timing` | `True`  | pass `--timing` (needed for `#delay` / event control in TBs) |
| `trace`  | `False` | pass `--trace`; the testbench's `$dumpvars` VCD is captured (see below) |
| `vopts`  | `[]`    | extra flags for the `verilator` invocation |
| `copts`  | `[]`    | extra flags for the C++ compiler (each passed as `-CFLAGS`) |

### `verilator_binary(name, top, srcs, deps, ...)`

Identical to `verilator_test` but produces a plain runnable target
(`bazel run //path:name -- +plusargs`). Same attributes.

### VCD traces

1. Set `trace = True` on the target (adds `--trace`).
2. Keep the `$dumpfile(...)` / `$dumpvars(...)` calls in the testbench — the
   filename in `$dumpfile` is what you get.

The sim runs through a launcher that points its working directory at a place
Bazel keeps, so the VCD is collected instead of discarded:

| how you run it            | where the VCD lands |
|---------------------------|---------------------|
| `bazel test //dv:alu_tb`  | `bazel-testlogs/dv/alu_tb/test.outputs/outputs.zip` (add `--zip_undeclared_test_outputs=false` to get `test.outputs/alu_tb.vcd` directly) |
| `bazel run //dv:alu_tb`   | `bazel-testlogs/dv/alu_tb/test.outputs/` (test targets always run in test mode) |
| `bazel run //dv:alu_sim`  | the directory you ran `bazel` from (`verilator_binary`, not a test) |

Anything else the sim writes to its cwd (coverage, logs) is captured the same
way.

### `verilator_lint(name, srcs, deps, top, strict, lint_off, vopts)`

Runs `verilator --lint-only -Wall` as a build step. With `strict = True`
(default) any warning fails `bazel build`. Silence individual checks with
`lint_off = ["UNUSEDPARAM", "IMPORTSTAR", ...]`.

## Common commands

```sh
bazel test //...                 # verilate + run every testbench
bazel test //dv:alu_tb           # one testbench
bazel test //dv:alu_tb --test_output=all   # see the full sim log
bazel test //dv:alu_tb --zip_undeclared_test_outputs=false   # VCD as a loose file
bazel run  //dv:alu_sim          # run the sim, VCD in the current directory
bazel build //hw:alu_lint        # lint gate
```
