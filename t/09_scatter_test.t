use strict;
use warnings;

use PDL;
use PDL::Parallel::MPI;
use Test::More;
use Test::PDL;

mpirun(4);

MPI_Init();
my $rank = MPI_Comm_rank();
my $a= sequence(4,4);
print "rank=$rank a=$a\n" if $rank == 0;
my $b=$a->scatter;
print "after rank=$rank b=$b\n";
MPI_Finalize();

exit if $rank != 3;
is_pdl $b, pdl(12,13,14,15);
done_testing();
