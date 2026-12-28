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
my $b=$rank * ones(2);
print "rank = $rank $a $b\n";
my $r_send 	= $a->send_nonblocking(($rank+1) % 4);
my $r_receive  = $b->receive_nonblocking(($rank-1) % 4);
print "waiting on send ($rank)\n";
MPI_Wait($r_send);
print "waiting on receive ($rank)\n";
MPI_Wait($r_receive);
print "after rank = $rank $a $b\n";
MPI_Finalize();

exit if $rank != 1;
is_pdl $b, zeroes(2);
done_testing();
