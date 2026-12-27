use strict;
use warnings;

use PDL;
use PDL::Parallel::MPI;
use Data::Dumper;
use Test::More;
use Test::PDL;

mpirun(2);

MPI_Init();
my $rank = MPI_Comm_rank(MPI_COMM_WORLD);
my $a=$rank * ones(2,2);
print "rank = $rank".$a;
PDL::Parallel::MPI::MPI_Send($a,1) if $rank == 0;
my @status_list = $rank == 1 ? MPI_Recv($a,0) : ();
print "rank=$rank ", Dumper status2hash(@status_list) if $rank == 1;
print "after receive: rank = $rank".$a;
MPI_Finalize();

exit if $rank != 1;
is_pdl $a, zeroes(2,2);;
done_testing();
