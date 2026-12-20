# Exploring the NOVA Hypervisor with GDB

A hands-on series for building, booting and stepping through the
[NOVA microhypervisor](https://github.com/udosteinberg/NOVA) on QEMU.

Each part is a self-contained folder with its own copy of NOVA as a git
submodule, pinned to the commit that part was written against.

```bash
git clone --recursive git@github.com:JohnLeClair/Exploring-NOVA-Hypervisor-with-GDB.git
```

Already cloned without `--recursive`?

```bash
git submodule update --init
```

## Parts

| Part | Topic |
| :--- | :--- |
| [Part 1](Part1-NOVA-Visual-Code-setup/) | Build, run and debug stock NOVA (AArch64) on QEMU with VS Code |
