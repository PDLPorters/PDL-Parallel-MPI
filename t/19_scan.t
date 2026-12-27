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

my $b=$a->scan; #use default op=>'+'
my $c=$a->scan(op=>'max');
print "rank = $rank, b=$b\n" ;
print "rank = $rank, c=$c\n" ;

MPI_Finalize();

exit if $rank != 2;
is_pdl $b, pdl(3,6,9,12);
is_pdl $c, pdl(2,4,6,8);
done_testing();
