use strict;
use warnings;

use PDL;
use PDL::Parallel::MPI;
use Test::More;
use Test::PDL;

mpirun(4);

MPI_Init();
my $rank = MPI_Comm_rank();
my $a=$rank * (sequence(4)+1);
my $b=$a->reduce_and_scatter;
print "rank = $rank, b=$b\n" ;

MPI_Finalize();

exit if $rank != 2;
is_pdl $b, pdl([18]);
done_testing();
