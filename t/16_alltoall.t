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
my $b=zeroes($a->dims);


if ($rank == 2) {
	print "rank = $rank, a=$a\n";
	print "rank = $rank, b=$b\n";
}
$b=$a->alltoall;
if ($rank == 2) {
	print "after rank = $rank, a=$a\n" ;
	print "after rank = $rank, b=$b\n" ;
}

MPI_Finalize();

exit if $rank != 2;
is_pdl $b, pdl(0,3,6,9);
done_testing();
