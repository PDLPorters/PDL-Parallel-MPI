use strict;
use warnings;
use PDL;
use PDL::Parallel::MPI;
use Test::More;
use Test::PDL;

mpirun(2);

MPI_Init();
my $rank = MPI_Comm_rank();
my $a=$rank * ones(4);
print "my rank is $rank and \$a is $a\n";
$a->move( 1 => 0);
print "my rank is $rank and \$a is $a\n";
MPI_Finalize();

exit if $rank != 0;
is_pdl $a, ones(4);
done_testing();
