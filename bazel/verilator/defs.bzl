"""Bazel rules for building and testing SystemVerilog with Verilator.

Rules
-----
  sv_library       Group `.sv`/`.svh` sources and propagate them to dependents.
  verilator_binary Verilate a design + testbench into a runnable simulation.
  verilator_test   Same as verilator_binary, but registered as a test target so
                   `bazel test` runs the simulation and fails on $error/$fatal/
                   a failed assertion.
  verilator_lint   Run `verilator --lint-only` as a build step (no simulation).

With trace = True the sim runs through a launcher (launcher.sh.tpl) that sets
its working directory to $TEST_UNDECLARED_OUTPUTS_DIR / $BUILD_WORKING_DIRECTORY
so the VCD it writes is kept rather than discarded.
"""

SvInfo = provider(
    doc = "SystemVerilog sources and include directories, transitively.",
    fields = {
        "srcs": "depset[File] of .sv/.svh/.v/.vh sources (dependencies first)",
        "incdirs": "depset[str] of directories to pass to Verilator as -I",
    },
)

_SV_EXTS = [".sv", ".svh", ".v", ".vh"]

def _dirs(files):
    return {f.dirname: None for f in files}.keys()

def _quote(s):
    return "'" + s.replace("'", "'\\''") + "'"

def _sv_sources(ctx):
    """(srcs depset, incdirs depset) for this target + its deps."""
    dep_srcs = [d[SvInfo].srcs for d in ctx.attr.deps]
    dep_incs = [d[SvInfo].incdirs for d in ctx.attr.deps]
    return (
        depset(direct = ctx.files.srcs, transitive = dep_srcs),
        depset(direct = _dirs(ctx.files.srcs), transitive = dep_incs),
    )

# -- sv_library ---------------------------------------------------------------

def _sv_library_impl(ctx):
    srcs, incdirs = _sv_sources(ctx)
    return [
        DefaultInfo(files = srcs),
        SvInfo(srcs = srcs, incdirs = incdirs),
    ]

sv_library = rule(
    implementation = _sv_library_impl,
    doc = "A collection of SystemVerilog sources (a package, a module, ...).",
    attrs = {
        "srcs": attr.label_list(allow_files = _SV_EXTS, mandatory = True),
        "deps": attr.label_list(providers = [SvInfo]),
    },
)

# -- shared Verilator plumbing ----------------------------------------------

_VERILATOR_ATTRS = {
    "top": attr.string(
        mandatory = True,
        doc = "Top module to verilate (usually the testbench module).",
    ),
    "srcs": attr.label_list(allow_files = _SV_EXTS),
    "deps": attr.label_list(providers = [SvInfo]),
    "trace": attr.bool(
        default = False,
        doc = "Pass --trace so the testbench's $dumpvars writes a VCD. The file " +
              "is captured under bazel-testlogs/<pkg>/<name>/test.outputs/ " +
              "(bazel test) or in $BUILD_WORKING_DIRECTORY (bazel run).",
    ),
    "timing": attr.bool(default = True, doc = "Pass --timing (delays, event control in TBs)."),
    "vopts": attr.string_list(doc = "Extra flags for the verilator invocation."),
    "copts": attr.string_list(doc = "Extra flags for the C++ compiler (-CFLAGS)."),
    "_includes": attr.label(default = "@verilator//:includes"),
    "_tools": attr.label(default = "@verilator//:tools"),
    "_launcher": attr.label(
        default = "//bazel/verilator:launcher.sh.tpl",
        allow_single_file = True,
    ),
    "_runfiles_lib": attr.label(default = "@bazel_tools//tools/bash/runfiles"),
}

def _verilator_env(ctx):
    """Returns (driver File, list of tool Files)."""
    tools = ctx.attr._tools.files.to_list()
    driver = None
    for f in tools:
        if f.basename == "verilator":
            driver = f
    if driver == None:
        fail("@verilator//:tools is missing the `verilator` driver")
    return driver, tools


def _verilate_args(ctx, incdirs):
    # The sim build is not the place to gate on lint: -Wno-fatal lets warnings
    # through, verilator_lint is the strict check. --quiet keeps the generated
    # make step from flooding Bazel's output on success.
    args = ["--assert", "-Wno-fatal", "--quiet"]
    if ctx.attr.timing:
        args.append("--timing")
    if ctx.attr.trace:
        args.append("--trace")
    for d in incdirs.to_list():
        args.append("-I" + d)
    for c in ctx.attr.copts:
        args += ["-CFLAGS", c]
    args += ctx.attr.vopts
    return args

def _run_verilator(ctx):
    """Verilate + build the sim; returns the executable File."""
    srcs, incdirs = _sv_sources(ctx)
    src_list = srcs.to_list()
    driver, tools = _verilator_env(ctx)

    out_exe = ctx.actions.declare_file(ctx.label.name + ".sim")
    objdir = ctx.actions.declare_directory(ctx.label.name + ".vobj")
    vargs = [
        "--binary",
        "--Mdir",
        objdir.path,
        "--top-module",
        ctx.attr.top,
        "-o",
        ctx.label.name,
        "-j",
        "0",
    ]
    vargs += _verilate_args(ctx, incdirs)
    vargs += [s.path for s in src_list]

    command = "\n".join([
        "set -eu",
        # Leave VERILATOR_ROOT unset: the perl driver derives it from its own
        # (symlink-resolved) location, which is the only value that stays
        # consistent inside Bazel's sandbox.
        "export OBJCACHE=",
        'export PATH="/usr/bin:/bin:${PATH:-}"',
        " ".join([_quote(driver.path)] + [_quote(a) for a in vargs]),
        "cp " + _quote(objdir.path + "/" + ctx.label.name) + " " + _quote(out_exe.path),
    ])

    ctx.actions.run_shell(
        outputs = [out_exe, objdir],
        inputs = depset(direct = src_list + tools, transitive = [ctx.attr._includes.files]),
        command = command,
        mnemonic = "Verilator",
        progress_message = "Verilating //%s:%s" % (ctx.label.package, ctx.label.name),
        use_default_shell_env = False,
    )
    return out_exe

# -- verilator_binary / verilator_test ------------------------------------

def _verilator_binary_impl(ctx):
    sim = _run_verilator(ctx)

    # The sim writes its VCD to the working directory, so wrap it in a launcher
    # that points cwd at a Bazel-collected location before exec'ing it.
    ctx.actions.expand_template(
        template = ctx.file._launcher,
        output = ctx.outputs.executable,
        substitutions = {"%{SIM}%": "%s/%s" % (ctx.workspace_name, sim.short_path)},
        is_executable = True,
    )

    runfiles = ctx.runfiles(files = [sim]).merge(
        ctx.attr._runfiles_lib[DefaultInfo].default_runfiles,
    )
    return [DefaultInfo(executable = ctx.outputs.executable, runfiles = runfiles)]

verilator_binary = rule(
    implementation = _verilator_binary_impl,
    doc = "Verilate a design into a runnable simulation binary (`bazel run`).",
    attrs = _VERILATOR_ATTRS,
    executable = True,
)

verilator_test = rule(
    implementation = _verilator_binary_impl,
    doc = "Verilate a testbench and run it as a test (`bazel test`).",
    attrs = _VERILATOR_ATTRS,
    test = True,
)

# -- verilator_lint ---------------------------------------------------------

def _verilator_lint_impl(ctx):
    srcs, incdirs = _sv_sources(ctx)
    src_list = srcs.to_list()
    driver, tools = _verilator_env(ctx)

    marker = ctx.actions.declare_file(ctx.label.name + ".lint.ok")
    largs = ["--lint-only", "--assert", "-Wall", "--quiet"]
    if not ctx.attr.strict:
        largs.append("-Wno-fatal")
    for code in ctx.attr.lint_off:
        largs.append("-Wno-" + code)
    if ctx.attr.top:
        largs += ["--top-module", ctx.attr.top]
    for d in incdirs.to_list():
        largs.append("-I" + d)
    largs += ctx.attr.vopts
    largs += [s.path for s in src_list]

    command = "\n".join([
        "set -eu",
        # Leave VERILATOR_ROOT unset: the perl driver derives it from its own
        # (symlink-resolved) location, which is the only value that stays
        # consistent inside Bazel's sandbox.
        'export PATH="/usr/bin:/bin:${PATH:-}"',
        " ".join([_quote(driver.path)] + [_quote(a) for a in largs]),
        "touch " + _quote(marker.path),
    ])

    ctx.actions.run_shell(
        outputs = [marker],
        inputs = depset(direct = src_list + tools, transitive = [ctx.attr._includes.files]),
        command = command,
        mnemonic = "VerilatorLint",
        progress_message = "Linting //%s:%s" % (ctx.label.package, ctx.label.name),
        use_default_shell_env = False,
    )
    return [DefaultInfo(files = depset([marker]))]

verilator_lint = rule(
    implementation = _verilator_lint_impl,
    doc = "Run `verilator --lint-only` over the sources; fails the build on lint errors.",
    attrs = {
        "top": attr.string(doc = "Optional top module for hierarchy-aware lint."),
        "srcs": attr.label_list(allow_files = _SV_EXTS),
        "deps": attr.label_list(providers = [SvInfo]),
        "strict": attr.bool(
            default = True,
            doc = "Treat warnings as errors (drop to warn-only when False).",
        ),
        "lint_off": attr.string_list(
            doc = "Verilator warning codes to silence, e.g. [\"UNUSEDPARAM\"].",
        ),
        "vopts": attr.string_list(),
        "_includes": attr.label(default = "@verilator//:includes"),
        "_tools": attr.label(default = "@verilator//:tools"),
    },
)
