"""Module extension that instantiates @verilator from the host toolchain."""

load(":repositories.bzl", "verilator_repo")

def _verilator_ext_impl(_mctx):
    verilator_repo(name = "verilator")

verilator = module_extension(
    implementation = _verilator_ext_impl,
    doc = "Discovers Verilator on the host and exposes it as @verilator.",
)
