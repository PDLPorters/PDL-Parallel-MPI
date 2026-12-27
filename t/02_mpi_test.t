use strict;
use warnings;
use PDL;
use PDL::Parallel::MPI;
use Test::More;

mpirun(2);

MPI_Init();
my $rank = MPI_Comm_rank(MPI_COMM_WORLD);
die "unexpected rank $rank" if $rank < 0 || $rank > 1;
MPI_Finalize();

exit if $rank != 0;
pass "all good";
done_testing();
