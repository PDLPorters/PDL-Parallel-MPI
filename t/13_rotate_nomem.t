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
my $b=($rank+2)**2 * ones(2);
print "rank = $rank $a $b\n";
$a->mpi_rotate(dest=>$b);
print "after 1 rank = $rank $a $b\n";
$b->set(0,- $b->at(0));
$b->mpi_rotate(dest=>$a, offset=>-1);
print "after 2 rank = $rank $a $b\n";
MPI_Finalize();

exit if $rank != 1;
is_pdl $a, pdl(-1,1);
is_pdl $b, pdl(0,0);
done_testing();
