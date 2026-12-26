use strict;
use warnings;

BEGIN {
	unless (@ARGV) {
		print "1..2\n";
		my $ret = system("mpirun -np 4 $0 yes");
		print STDERR "mpirun error\n" if $ret;
		print ($ret == 0 ? "ok 2\n" : "nok 2\n");
		exit;
	}
}

use PDL;
use PDL::Parallel::MPI;

MPI_Init();
my $rank = MPI_Comm_rank();
my $a=$rank * ones(2);
my $b=$rank * ones(2);
print "rank = $rank $a $b \n";
my $r_send 	= $a->send_nonblocking(($rank+1) % 4);
my $r_receive  = $b->receive_nonblocking(($rank-1) % 4);
print "waiting on send ($rank)\n";
$r_send->wait;
print "waiting on receive ($rank)\n";
$r_receive->wait;
print "rank = $rank $a $b \n";
if ($rank == 1) { print ($b->at(0) == 0 ? "ok 1\n" : "nok 1\n"); }
MPI_Finalize();
