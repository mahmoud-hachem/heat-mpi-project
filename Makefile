# One-command build for the whole project:
#
#     make            # builds ./heat plus every per-part binary
#     make test       # serial vs strips vs blocks, bit-for-bit (local, P = 1..6)
#
# ./heat is the single executable required by the specification:
#     ./heat --decomp serial --case V --N 64 --r 0.2 --T 0.05
#     mpirun -np 4 ./heat --decomp blocks --case 2 --N 512 --r 0.2 --steps 500 --out u.bin
# Build it at the same absolute path on every VM (Open MPI does not copy binaries).

MPICXX   ?= mpic++
CXXFLAGS ?= -std=c++17 -O2 -ffp-contract=off
BUILD    := build

all: heat parts

heat: src/heat_main.cpp $(BUILD)/serial.o $(BUILD)/strips.o $(BUILD)/blocks.o
	$(MPICXX) $(CXXFLAGS) $^ -o $@

$(BUILD)/serial.o: part1/src/serial.cpp | $(BUILD)
	$(MPICXX) $(CXXFLAGS) -Dmain=serial_main -c $< -o $@

$(BUILD)/strips.o: part2/src/strips.cpp | $(BUILD)
	$(MPICXX) $(CXXFLAGS) -Dmain=strips_main -c $< -o $@

$(BUILD)/blocks.o: part3/src/blocks.cpp | $(BUILD)
	$(MPICXX) $(CXXFLAGS) -Dmain=blocks_main -c $< -o $@

$(BUILD):
	mkdir -p $@

# Per-part binaries (part0 tools, part1/heat, part2/heat_strips, part3/heat_blocks),
# still used by the benchmark scripts and the logged results.
parts:
	$(MAKE) -C part0
	$(MAKE) -C part1
	$(MAKE) -C part2
	$(MAKE) -C part3

test: heat
	./tests/check_all.sh

clean:
	rm -rf $(BUILD) heat
	-$(MAKE) -C part0 clean
	-$(MAKE) -C part1 clean
	-$(MAKE) -C part2 clean
	-$(MAKE) -C part3 clean

.PHONY: all parts test clean
