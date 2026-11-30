#!/usr/bin/env bash
# Live demo: Parallel 2D Heat Diffusion with MPI over Tailscale
#
# Usage:
#   ./demo.sh          run every step, pausing between them
#   ./demo.sh 2        run only step 2 (0..5)
#   AUTO=1 ./demo.sh   no pauses (dry run tonight)
#
# Settings: change here or override on the command line, e.g.
#   P_BLOCKS=4 ./demo.sh 1
# Run from the root of heat-mpi-project, after `make` on every VM.
set -u

HOSTS=${HOSTS:-part4/hosts_all}  # 3 VMs x 2 slots (heat-1, heat-2, heat-3 Tailscale IPs)
HEAT=${HEAT:-$PWD/heat}        # built by `make`; absolute path, same on every VM
P_BLOCKS=${P_BLOCKS:-6}        # processes for blocks runs (6 = 3x2 grid)
P_STRIPS=${P_STRIPS:-3}        # processes for strips runs (1 strip per VM)
R=${R:-0.2}                    # r = alpha*dt/h^2, must be <= 0.25
NV=${NV:-16}                   # N for the heat-map steps 1-2 (16 on hotspot, 32 on fast Wi-Fi). Steps grow like N^2 and each
                               # step pays 30-120 ms of latency on the hotspot, so keep it small
S3=${S3:-100}                  # steps for the correctness check (step 3)
S5=${S5:-50}                   # steps for the timing runs (step 5)
OUT=${OUT:-demo_out}           # where .bin / .png / .gif files go
AUTO=${AUTO:-0}

# Same MPI flags as the README: traffic pinned to tailscale0
MPI="mpirun --hostfile $HOSTS --map-by node --mca oob_tcp_if_include tailscale0 --mca btl_tcp_if_include tailscale0 --mca btl tcp,self"

DIR=$(cd "$(dirname "$0")" && pwd)
PLOT="python3 $DIR/plot.py"
mkdir -p "$OUT"

title() { echo; echo "=================================================="; echo "  $*"; echo "=================================================="; }
run()   { echo; echo "\$ $*"; "$@"; }
pause() { [ "$AUTO" = 1 ] && return; echo; read -rp ">>> Press Enter for the next part..." _; }

step0() {
  title "STEP 0 - Cluster check"
  [ -x "$HEAT" ] || { echo "No solver at $HEAT - run 'make' in the repo root (on every VM)."; exit 1; }
  run tailscale status
  run cat "$HOSTS"
  run $MPI -np 3 hostname
  echo; echo "Expect: 3 different hostnames."
}

step1() {
  title "STEP 1 - Case 1: four hot edges, blocks, P=$P_BLOCKS, N=$NV"
  for T in 0.02 0.05 0.1 0.25; do
    run $MPI -np "$P_BLOCKS" $HEAT --case 1 --N "$NV" --r "$R" --T "$T" \
        --decomp blocks --out "$OUT/c1_T$T.bin"
  done
  run $PLOT "$NV" "$OUT"/c1_T0.02.bin "$OUT"/c1_T0.05.bin "$OUT"/c1_T0.1.bin "$OUT"/c1_T0.25.bin
  echo
  echo "Expect centre: T=0.02 ~0.05 | T=0.05 ~0.40 | T=0.1 ~0.78 | T=0.25 ~0.99"
  echo "Theory: u_centre ~ 1 - (16/pi^2) exp(-2 pi^2 t). min >= 0, max = 1."
}

step2() {
  title "STEP 2 - Case 2: hot top/bottom, strips, P=$P_STRIPS, N=$NV"
  for T in 0.4 0.6; do
    run $MPI -np "$P_STRIPS" $HEAT --case 2 --N "$NV" --r "$R" --T "$T" \
        --decomp strips --out "$OUT/c2_T$T.bin"
  done
  run $PLOT "$NV" "$OUT"/c2_T0.4.bin "$OUT"/c2_T0.6.bin
  echo
  echo "Expect: centre = 0.500 at both times (steady state), symmetric picture."
}

step3() {
  title "STEP 3 - Correctness: serial = strips = blocks, bit for bit"
  A="--case 2 --N 128 --r $R --steps $S3"
  run $HEAT $A --decomp serial --out "$OUT/ser.bin"
  run $MPI -np 4 $HEAT $A --decomp strips --out "$OUT/str.bin"
  run $MPI -np "$P_BLOCKS" $HEAT $A --decomp blocks --out "$OUT/blk.bin"
  echo
  echo "\$ cmp ser.bin str.bin && cmp ser.bin blk.bin"
  if cmp "$OUT/ser.bin" "$OUT/str.bin" && cmp "$OUT/ser.bin" "$OUT/blk.bin"; then
    echo "IDENTICAL: strips (P=4, uneven 32/32/32/31 rows) and blocks (P=$P_BLOCKS) match serial."
  else
    echo "DIFFERENT: check ghost rows / neighbour ranks (or mixed x86/ARM VMs)."
  fi
}

step4() {
  title "STEP 4 - Stability: r = 0.3 must be refused"
  if run $HEAT --case 1 --N 64 --r 0.3 --steps 100 --decomp serial; then
    echo "WARNING: the program accepted an unstable r!"
  else
    echo "OK: refused (exit code $?). Limit in 2D: r <= 1/4, since worst g = 1 - 8r."
  fi
}

step5() {
  title "STEP 5 - Timings: N=128 vs N=1024, $S5 steps"
  for N in 128 1024; do
    run $HEAT --case 1 --N "$N" --r "$R" --steps "$S5" --decomp serial
    run $MPI -np "$P_BLOCKS" $HEAT --case 1 --N "$N" --r "$R" --steps "$S5" --decomp strips
    run $MPI -np "$P_BLOCKS" $HEAT --case 1 --N "$N" --r "$R" --steps "$S5" --decomp blocks
  done
  echo
  echo "Read: comm share = t_comm / t_total. Expect it large at N=128, smaller at N=1024."
  echo "Live change template:"
  echo "  $MPI -np <P> $HEAT --case 1 --N <N> --r $R --steps $S5 --decomp <strips|blocks>"
}

if [ $# -ge 1 ]; then
  "step$1"
else
  for s in 0 1 2 3 4 5; do "step$s"; [ "$s" != 5 ] && pause; done
  title "DEMO DONE - images in $OUT/"
fi
