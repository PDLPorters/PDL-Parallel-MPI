use strict;
use warnings;

use PDL;
use PDL::Parallel::MPI;
use Test::More;
use Test::PDL;

mpirun(2);

MPI_Init();
my $rank = MPI_Comm_rank();
my $a=float($rank * ones(2));
print "rank = $rank".$a,"\n";
MPI_Send($a,0,42)   if $rank == 1;
MPI_Recv($a,1,42)   if $rank == 0;
print "rank = $rank".$a,"\n";
MPI_Finalize();

exit if $rank != 0;
is_pdl $a, float(1,1);
done_testing();
