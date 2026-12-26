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
use Data::Dumper;

MPI_Init();
my $rank = MPI_Comm_rank();
my $a=$rank * ones(2);
print "rank = $rank pdl=$a\n";
$a->broadcast(3);
print "rank = $rank pdl=$a\n";
print (sum($a) == 6 ? "ok 1\n" : "nok 2\n") if $rank == 0;
MPI_Finalize();


