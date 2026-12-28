use strict;
use warnings;

use PDL;
use PDL::Parallel::MPI;
use Test::More;
use Test::PDL;

mpirun(4);

MPI_Init();
my $rank = MPI_Comm_rank();
my $a=$rank * ones(2);
print "rank = $rank pdl=$a\n";
MPI_Bcast($a, 3); # make 3 be "root" which broadcasts
print "after rank = $rank pdl=$a\n";
MPI_Finalize();

exit if $rank != 0;
is_pdl $a, pdl(3,3);
done_testing();
