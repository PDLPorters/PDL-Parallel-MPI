use strict;
use warnings;

use PDL;
use PDL::Parallel::MPI;
use Test::More;
use Test::PDL;

mpirun(3);

MPI_Init();
my $rank = MPI_Comm_rank();
my $a=$rank * ones(2);
print "rank = $rank ".$a,"\n";
$a->mpi_rotate();
print "after 1 rank = $rank ".$a,"\n";
if ($rank == 1) { is_pdl $a, zeroes(2) }
$a->mpi_rotate(offset=>-1);
print "after 2 rank = $rank ".$a,"\n";
if ($rank == 1) { is_pdl $a, ones(2) }
MPI_Finalize();

exit if $rank != 1;
done_testing();
