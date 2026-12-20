#!/bin/bash
# Start NOVA (aarch64, QEMU virt) paused with a GDB stub on :1234.
# Launched by the C/C++ debugger (launch.json "debugServerPath"); prints
# QEMU-READY once the stub is listening, then relays the NOVA serial console.

cd "$(dirname "$0")/../NOVA" || exit 1
IMG=build-aarch64-dbg/aarch64-qemu-nova.elf
PORT=${GDB_PORT:-1234}   # must match miDebuggerServerAddress in launch.json

if ss -ltn "sport = :$PORT" | grep -q LISTEN; then
    echo "Port $PORT is already in use (old QEMU still running?)" >&2
    exit 1
fi

qemu-system-aarch64 -m 512 -smp 4 -no-reboot -display none -monitor none \
    -serial stdio -cpu max \
    -M virt,virtualization=on,secure=off,gic-version=2,iommu=smmuv3 \
    -gdb tcp::$PORT -S -kernel "$IMG" < /dev/null &
QEMU=$!
trap 'kill $QEMU 2>/dev/null' EXIT INT TERM HUP

for _ in $(seq 50); do
    ss -ltn "sport = :$PORT" | grep -q LISTEN && break
    kill -0 $QEMU 2>/dev/null || exit 1
    sleep 0.1
done

echo QEMU-READY
wait $QEMU
