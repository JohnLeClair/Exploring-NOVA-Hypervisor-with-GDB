# Part 1 — Building, Running and Debugging NOVA on QEMU with VS Code

This part gets a **stock** build of the [NOVA microhypervisor](https://github.com/udosteinberg/NOVA)
running on QEMU's Arm `virt` board, with one-key build, run and source-level
GDB debugging from Visual Studio Code.

By the end you will be able to press **F5** in VS Code and stop on the very
first instruction NOVA executes.

Note on Claude usage: I used Claude to clean up my original README.md notes. It is 
good at Readme cleanup/beautify tasks (making pretty tables, etc) and doesn't cause human brain drain. 

```
NOVA Microhypervisor #ec4a879-0x0 (aarch64): ... [gcc 15.2.1]

[ -1] PSCI: Version 0.2 States 0x31
[  0] CORE: 00:00:00:00 Unknown Unknown r0p0 PA:5 XNX:1 GIC:0
[  1] CORE: 00:00:00:01 Unknown Unknown r0p0 PA:5 XNX:1 GIC:0
[  2] CORE: 00:00:00:02 Unknown Unknown r0p0 PA:5 XNX:1 GIC:0
[  3] CORE: 00:00:00:03 Unknown Unknown r0p0 PA:5 XNX:1 GIC:0
[  0] TIME: 39ms 0ms/30ms
[  0] ROOT: No image provided
```

> `ROOT: No image provided` is expected. NOVA is only the microhypervisor; with
> no root task (user-space program) loaded it boots, prints this, and idles the CPUs.
> I will be adding Part 2: which will be addint a very simple root task. The one I tinkered
> with learning how this worked.

## What's in this folder

This folder is self-contained: open it in VS Code and everything works.

| Path | Purpose |
| :--- | :--- |
| `NOVA/` | Git submodule: upstream NOVA, pinned to commit `ec4a8794` (`release-26.43.0`) |
| `.vscode/tasks.json` | Build / run / debug-build / clean tasks, all using NOVA's own Makefile |
| `.vscode/launch.json` | F5 debug configuration (C/C++ extension + GDB) |
| `.vscode/qemu-gdb.sh` | Starts QEMU paused with a GDB stub; launched by the debugger |
| `.vscode/c_cpp_properties.json` | IntelliSense include paths and defines |

The NOVA submodule is never modified. The tasks pass `ARCH=aarch64`,
`BOARD=qemu` and `PREFIX_aarch64=<toolchain>` to NOVA's Makefile as
environment variables, and build output goes to `NOVA/build-*`, which NOVA's
own `.gitignore` ignores.

## 1. Prerequisites

Tested on Ubuntu 22.04 (x86_64 host).

### QEMU and make

```bash
sudo apt install qemu-system-arm make git
```

### Arm GNU Toolchain 15.2 (aarch64 bare-metal)

NOVA requires **gcc ≥ 14.4** and **binutils ≥ 2.45**, which Ubuntu 22.04 does
not ship. Use Arm's prebuilt bare-metal toolchain (gcc 15.2.1, binutils 2.45.1),
which also includes a matching `aarch64-none-elf-gdb`:

```bash
mkdir -p ~/tools && cd ~/tools
```
```bash
wget https://developer.arm.com/-/media/Files/downloads/gnu/15.2.rel1/binrel/arm-gnu-toolchain-15.2.rel1-x86_64-aarch64-none-elf.tar.xz
```
```bash
tar xf arm-gnu-toolchain-15.2.rel1-x86_64-aarch64-none-elf.tar.xz
```
```bash
~/tools/arm-gnu-toolchain-15.2.rel1-x86_64-aarch64-none-elf/bin/aarch64-none-elf-g++ --version
```

(Downloads page: <https://developer.arm.com/downloads/-/arm-gnu-toolchain-downloads>.)

If you put the toolchain somewhere else, update the path in three places:
`PREFIX_aarch64` in `.vscode/tasks.json`, `miDebuggerPath` in
`.vscode/launch.json`, and `compilerPath` in `.vscode/c_cpp_properties.json`.

### VS Code

Install VS Code and the **C/C++** extension (`ms-vscode.cpptools`).

## 2. Get the source

```bash
git clone --recursive git@github.com:JohnLeClair/Exploring-NOVA-Hypervisor-with-GDB.git
```

Already cloned without `--recursive`?

```bash
git submodule update --init
```

## 3. Build and run from the command line (optional)

I added a make run task so VS Code does all of this for you (next section), but ... it's useful to see what
the tasks run under da hood. 

```bash
cd Exploring-NOVA-Hypervisor-with-GDB/Part1-NOVA-Visual-Code-setup/NOVA
```
```bash
export ARCH=aarch64 BOARD=qemu PREFIX_aarch64=$HOME/tools/arm-gnu-toolchain-15.2.rel1-x86_64-aarch64-none-elf/bin/aarch64-none-elf-
```
```bash
make -j$(nproc)
```
```bash
make run
```

`make run` boots `build-aarch64/aarch64-qemu-nova.elf` in QEMU with the
serial console in your terminal. **Quit QEMU with `Ctrl-A` then `X`.**

The first `make` also creates `NOVA/Makefile.conf` from NOVA's
`Makefile.conf.example` (it is gitignored). The environment variables above
take precedence over its defaults, and the QEMU command comes from it:

```
qemu-system-aarch64 -m 512 -smp 4 -no-reboot -display none -serial mon:stdio \
  -cpu max -M virt,virtualization=on,secure=off,gic-version=2,iommu=smmuv3 \
  -kernel build-aarch64/aarch64-qemu-nova.elf
```

`virtualization=on` gives the guest EL2, which NOVA needs because it runs as
the hypervisor.

## 4. Build, run and debug in VS Code

Open **this folder** (not `NOVA/`) in VS Code:

```bash
code Exploring-NOVA-Hypervisor-with-GDB/Part1-NOVA-Visual-Code-setup
```

| Action | How |
| :--- | :--- |
| Build | **Ctrl+Shift+B** (`NOVA: build`) |
| Run | Ctrl+Shift+P → *Tasks: Run Task* → **NOVA: run in QEMU** |
| Debug | **F5** → *NOVA: debug in QEMU (aarch64)* |
| Clean | *Tasks: Run Task* → **NOVA: clean** |

### What F5 does

1. **`NOVA: build debug`** (preLaunchTask) builds a separate copy with debug
   symbols into `build-aarch64-dbg/`. The normal build is stripped (`-s`), so
   the debug build overrides `OFLAGS='-Os -g'` and drops `-s` from `LFLAGS`.
   (`-Og` fails to link, so `-Os` is kept.)
2. The C/C++ debugger runs **`.vscode/qemu-gdb.sh`** (`debugServerPath`). It
   starts QEMU paused (`-S`) with a GDB stub on `:1234`, waits until the stub
   is listening, then prints `QEMU-READY`.
3. When the debugger sees `QEMU-READY` (`serverStarted`) it attaches
   `aarch64-none-elf-gdb` to `localhost:1234`.
4. With `"stopAtConnect": true` it stops immediately on the first instruction.
5. NOVA's serial console appears in the **Debug Console** panel.
6. Stopping the debugger kills QEMU and frees the port.

## 5. Where can I set the first breakpoint?

Earlier than `init()`. The AArch64 boot path is:

| # | Where | Address | Notes |
| :- | :--- | :--- | :--- |
| 1 | `__init_bsp` — `src/aarch64/start.S` | `0x4e000000` | ELF entry. QEMU sets every CPU's PC here at reset, so **you're already here when GDB attaches**. MMU off. |
| 2 | rest of `start.S`: EL setup, page tables, MMU on, "jump high" | `0x4e00xxxx` | Still running at physical addresses. |
| 3 | `.Lhigh` → `bl preinit` — `src/aarch64/init.cpp` | `0xff80…` | First C++ code; parses the command line. |
| 4 | `init()` — `src/aarch64/init.cpp` | `0xff80…` | Memory allocator, constructors, prints the banner. |

Why breakpoints work both before and after the MMU is enabled: the linker
script (`src/hypervisor.ld`) links the `.init` section at its physical load
address and `.text` onward at high virtual addresses, so code always runs at
the address it was linked for.

Things to know:

- A breakpoint **on** `__init_bsp` won't fire — you're already on it and
  `continue` runs past it. Step from the attach point instead (**F11**, or
  the Disassembly view for single instructions).
- Only CPU 0 runs at first. CPUs 1–3 sit halted at `__init_bsp` until NOVA
  starts them through PSCI; secondary cores begin at `__init_spin`.
- Backtraces below `preinit`/`init` stop with "corrupt stack?" because the
  assembly has no unwind info. That's expected.

The same thing from a plain GDB command line, run from this folder after the
**NOVA: build debug** task has run once:

```bash
.vscode/qemu-gdb.sh &
```
```bash
~/tools/arm-gnu-toolchain-15.2.rel1-x86_64-aarch64-none-elf/bin/aarch64-none-elf-gdb NOVA/build-aarch64-dbg/aarch64-qemu-nova -ex "target remote :1234" -ex "break preinit" -ex continue
```

To use a different port, set `GDB_PORT` for the script (for example
`GDB_PORT=1235 .vscode/qemu-gdb.sh &`) and connect GDB to that port. For F5,
also change `miDebuggerServerAddress` in `launch.json`.

## Troubleshooting (THings I found out the hard way)

**"Port 1234 is already in use" in the Debug Console.** An older QEMU is still
running. Find it with:

```bash
ss -ltnp | grep 1234
```

**Why not a background preLaunchTask for QEMU?** That's the common recipe
(a background task with a problem matcher signalling "ready"), but in testing
VS Code never received the ready signal and hung on *"Waiting for
preLaunchTask…"*. Letting the C/C++ debugger launch QEMU itself
(`debugServerPath` + `serverStarted`) avoids task readiness entirely.

**x86_64.** NOVA also builds for x86_64 (`make ARCH=x86_64` in `NOVA/`, which
even works with Ubuntu 22.04's gcc 11) and boots under KVM with `make ARCH=x86_64 run`.
