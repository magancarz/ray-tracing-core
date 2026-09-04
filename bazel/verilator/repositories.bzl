"""Repository rule that exposes a host Verilator install as @verilator."""

_BUILD_FILE = """\
package(default_visibility = ["//visibility:public"])

filegroup(
    name = "includes",
    srcs = glob(["include/**"], allow_empty = False),
)

filegroup(
    name = "tools",
    srcs = [
        "bin/verilator",
        "bin/verilator_bin",
        "bin/verilator_includer",
    ],
)
"""

# Files copied/symlinked out of $VERILATOR_ROOT/bin. `verilator` is the perl
# driver, `verilator_bin` the actual compiler, `verilator_includer` is used by
# the generated Makefile during --binary builds.
_BIN_TOOLS = ["verilator", "verilator_bin", "verilator_includer"]

def _detect_root(rctx):
    root = rctx.os.environ.get("VERILATOR_ROOT", "").strip()
    if root:
        return root

    found = rctx.which("verilator")
    if found == None:
        fail(
            "Verilator not found. Set VERILATOR_ROOT or put `verilator` on PATH " +
            "before running bazel.",
        )
    res = rctx.execute([str(found), "--getenv", "VERILATOR_ROOT"])
    if res.return_code != 0:
        fail("`verilator --getenv VERILATOR_ROOT` failed:\n" + res.stderr)
    root = res.stdout.strip()
    if not root:
        # Some installs don't report it; derive from the driver location
        # (<root>/bin/verilator).
        root = str(rctx.path(found).dirname.dirname)
    return root

def _verilator_repo_impl(rctx):
    root = rctx.path(_detect_root(rctx))
    if not root.exists:
        fail("VERILATOR_ROOT does not exist: {}".format(root))

    include = root.get_child("include")
    if not include.get_child("verilated.h").exists:
        fail("No Verilator headers under {}/include".format(root))

    # Copy headers in so the tree is self-contained; symlink the (larger)
    # binaries.
    res = rctx.execute(["cp", "-RL", str(include), "include"])
    if res.return_code != 0:
        fail("failed to copy Verilator headers:\n" + res.stderr)

    # Copy (don't symlink) the driver + compiler: the perl driver resolves its
    # own root from its on-disk location, so it must physically live next to the
    # copied headers or it rejects VERILATOR_ROOT as "inconsistent".
    bindir = root.get_child("bin")
    mk = rctx.execute(["mkdir", "-p", "bin"])
    if mk.return_code != 0:
        fail("failed to create bin/:\n" + mk.stderr)
    for tool in _BIN_TOOLS:
        src = bindir.get_child(tool)
        if not src.exists:
            fail("missing Verilator tool: {}".format(src))
        res = rctx.execute(["cp", "-L", str(src), "bin/" + tool])
        if res.return_code != 0:
            fail("failed to copy {}:\n{}".format(src, res.stderr))

    rctx.file("BUILD.bazel", _BUILD_FILE)
    rctx.file("WORKSPACE", "")

verilator_repo = repository_rule(
    implementation = _verilator_repo_impl,
    doc = "Exposes a host Verilator installation as an external repository.",
    environ = ["VERILATOR_ROOT", "PATH"],
    local = True,
)
