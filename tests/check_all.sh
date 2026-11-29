#!/usr/bin/env bash
# Correctness evidence (deliverable 3): runs serial, strips and blocks through the
# single ./heat executable for several N, P and cases, and checks that every
# parallel field file is bit-for-bit identical to the serial one (cmp).
#
# Usage:  ./tests/check_all.sh                 # local, oversubscribed
#         MPIRUN_ARGS="--hostfile part3/hosts_3vm_P4 --mca oob_tcp_if_include tailscale0 \
#           --mca btl_tcp_if_include tailscale0 --mca btl tcp,self" ./tests/check_all.sh
set -u
cd "$(dirname "$0")/.."
HEAT="$(pwd)/heat"
MPIRUN_ARGS="${MPIRUN_ARGS:---oversubscribe}"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

pass=0; fail=0
for case_id in 1 2 V; do
  for N in 8 10 33 64 101; do
    "$HEAT" --decomp serial --case "$case_id" --N "$N" --r 0.25 --steps 50 \
        --out "$TMP/serial.bin" > /dev/null || { echo "serial failed"; exit 1; }
    for decomp in strips blocks; do
      for P in 1 2 3 4 5 6; do
        # Strips need at least one interior row per rank.
        if [ "$decomp" = strips ] && [ "$P" -gt $((N - 1)) ]; then continue; fi
        out="$TMP/${decomp}_${P}.bin"
        mpirun $MPIRUN_ARGS -np "$P" "$HEAT" --decomp "$decomp" --case "$case_id" \
            --N "$N" --r 0.25 --steps 50 --out "$out" > /dev/null 2>&1
        if cmp -s "$TMP/serial.bin" "$out"; then
          pass=$((pass + 1))
        else
          fail=$((fail + 1)); echo "DIFFERENT: case=$case_id N=$N decomp=$decomp P=$P"
        fi
      done
    done
  done
done
echo "bit-identical to serial: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
