# AME LLVM · ZTT v0.6

This repository maintains LLVM and Clang patches for the draft RISC-V Attached
Matrix Extension Ztt v0.6. The local feature name is `boscztt`. The
`llvm-project` submodule points to upstream LLVM commit
`b010a18d2b648cab83c83967ff26b8fde11acdc6`
(`[mlir][ODS] Allow parameters on side-effect resources (#213792)`).

## Prepare the source

```sh
git clone --single-branch --branch ztt-v0.6 https://github.com/OpenXiangShan/AME_llvm.git
cd AME_llvm
./prepare-llvm.sh
```

On first run, the script downloads the full LLVM Git history reachable from
upstream branches and tags, then checks out the pinned commit in `llvm-project/`.
It applies the AME patch series in a separate worktree at `.work/llvm-project/`.
Use that worktree to build or edit the AME sources. The first run requires
access to GitHub and several gigabytes of disk space. The script also upgrades
shallow LLVM submodules created by earlier versions.

To initialize and inspect the upstream submodule on its own, run the following
commands. They should report the pinned SHA and `false`, respectively.

```sh
git submodule update --init --checkout --no-recommend-shallow --no-single-branch -- llvm-project
git -C llvm-project rev-parse HEAD
git -C llvm-project rev-parse --is-shallow-repository
```

After preparing the source, see `.work/llvm-project/README.md` and
`.work/llvm-project/llvm/docs/RISCVBoscZtt.md` for implementation details.

## Build and test

The build requires CMake, Ninja, Python 3, and a host C++ compiler supported by
the pinned version of LLVM. Run these commands from the repository root.

```sh
cmake -S .work/llvm-project/llvm -B build-boscztt -G Ninja \
  -DCMAKE_BUILD_TYPE=Release \
  -DLLVM_ENABLE_PROJECTS=clang \
  -DLLVM_TARGETS_TO_BUILD=RISCV \
  -DLLVM_ENABLE_ASSERTIONS=ON

cmake --build build-boscztt --target \
  clang clang-resource-headers llc opt llvm-as llvm-dis llvm-mc \
  llvm-objdump llvm-readobj FileCheck count not split-file

build-boscztt/bin/llvm-lit -sv \
  -Dllvm_tools_dir="$PWD/build-boscztt/bin" \
  .work/llvm-project/llvm/test/CodeGen/RISCV/boscztt \
  .work/llvm-project/clang/test/CodeGen/RISCV/boscztt \
  .work/llvm-project/clang/test/Sema/RISCV/boscztt
```

## Patch provenance and scope

The first two patches reproduce the source trees of the original `ztt-v0.6`
implementation commit `3c81fb3fb787de72a26e1dd6f2b1329645e787f8` and README update
`d51ccae5a8430cf11c91f5c1a562307e8fd3faf1`, including the original author
metadata and commit messages. The third patch adds per-file modification
notices and expands the draft specification attribution.

| Area | Files | Changes |
| --- | ---: | --- |
| `clang/` | 80 | Matrix types and builtins, semantic analysis, AST serialization, code generation, target options, generated headers, and tests |
| `llvm/` | 55 | LLVM IR and verification, RISC-V instruction encodings, assembly and disassembly, instruction selection, calling conventions, register preservation, tests, and documentation |
| Root | 2 | README and ignore rules |
| Total | 137 | 67 new files and 70 modified upstream files |

The `ztt-v0.6-dev` branch contains the separate LLVM 21 toolchain binary archive.

## Update the patches

Commit changes in the generated worktree. Export the complete series from the
same pinned base to an empty directory. Replay the exported series to verify it
before replacing the files in `patches/`.

```sh
base=$(git rev-parse HEAD:llvm-project)
patch_output=$(mktemp -d)
git -C .work/llvm-project format-patch \
  --no-signature --no-cover-letter --full-index --binary \
  --base="$base" -o "$patch_output" "$base"..HEAD
```

After updating the patches, save any worktree edits or commits you want to keep
before recreating the worktree.

```sh
git -C llvm-project worktree remove "$PWD/.work/llvm-project"
./prepare-llvm.sh
```

## License

The LLVM and AME source code is distributed under the Apache License 2.0 with
LLVM Exceptions. The full LLVM license and legacy notices are in
[LICENSE.TXT](LICENSE.TXT). The LLVM checkout also contains the original
component-specific and third-party license files. Include the applicable license
and attribution notices when redistributing the patched sources or a built
toolchain.

[NOTICE](NOTICE) identifies the LLVM and Clang upstream notices and credits the
material adapted from the Ztt v0.6 draft. The identified draft material is
licensed under CC BY 4.0.
