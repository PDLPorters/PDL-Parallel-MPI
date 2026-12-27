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

my $b=$a->allreduce; #use default op=>'+'
my $c=$a->allreduce(op=>'max');
if ($rank == 1) {
	print "rank = $rank, b=$b\n" ;
	print "rank = $rank, c=$c\n" ;
}

MPI_Finalize();

exit if $rank != 1;
is_pdl $b, pdl(6,12,18,24);
is_pdl $c, pdl(3,6,9,12);
done_testing();
