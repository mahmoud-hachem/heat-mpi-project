// Single entry point required by the project specification (Section 3):
//
//     heat --decomp serial|strips|blocks --case 1|2|V --N ... --r ... (--steps n | --T t) [--out file]
//
// The three solvers stay in their own files (part1/src/serial.cpp,
// part2/src/strips.cpp, part3/src/blocks.cpp) so each part can still be
// built and graded on its own. The top-level Makefile compiles each file with
// its main() renamed (-Dmain=serial_main, ...) and links them with this
// dispatcher, which only reads --decomp and forwards the full argument list.
// The numerical code is therefore exactly the code that was verified
// bit-for-bit in Parts 1-3.

#include <cstdlib>
#include <cstring>
#include <iostream>
#include <string>

int serial_main(int argc, char* argv[]);
int strips_main(int argc, char* argv[]);
int blocks_main(int argc, char* argv[]);

static int launched_ranks()
{
    // Set by Open MPI (and MPICH) for every process started by mpirun.
    for (const char* var : {"OMPI_COMM_WORLD_SIZE", "PMI_SIZE"}) {
        if (const char* v = std::getenv(var)) return std::atoi(v);
    }
    return 1;
}

int main(int argc, char* argv[])
{
    std::string decomp = "serial";
    for (int a = 1; a + 1 < argc; ++a) {
        if (std::strcmp(argv[a], "--decomp") == 0) decomp = argv[a + 1];
    }

    if (decomp == "serial") {
        if (launched_ranks() > 1) {
            std::cerr << "--decomp serial runs on one process; launch it without "
                         "mpirun or with -np 1 (use --decomp strips or blocks for P > 1).\n";
            return 1;
        }
        return serial_main(argc, argv);
    }
    if (decomp == "strips") return strips_main(argc, argv);
    if (decomp == "blocks") return blocks_main(argc, argv);

    std::cerr << "Unknown --decomp '" << decomp << "': use serial, strips or blocks.\n";
    return 1;
}
