use strict;
use warnings;

use PDL;
use PDL::Parallel::MPI;
use Test::More;
use Test::PDL;

mpirun(2);

MPI_Init();
my $rank = MPI_Comm_rank();
my $a=$rank * ones(2);
print "rank = $rank".$a,"\n";
my $r;
$r 	= $a->send_nonblocking(0) if $rank == 1;
$r 	= $a->receive_nonblocking(1) if $rank == 0;
print "waiting on communications (rank = $rank)\n";
MPI_Wait($r);
print "after rank = $rank ".$a,"\n";
MPI_Finalize();

exit if $rank != 0;
is_pdl $a, pdl(1,1);
done_testing();
