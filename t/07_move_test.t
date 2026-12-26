use strict;
use warnings;

print "1..1" unless @ARGV;
use PDL;
use PDL::Parallel::MPI;
mpirun(2);

MPI_Init();
my $rank = MPI_Comm_rank();
my $a=$rank * ones(2);
print "rank = $rank".$a,"\n";
$a->move( 1 => 0);
print "rank = $rank".$a,"\n";
if ($rank ==0) { print ($a->at(0) == 1 ? "ok 1\n" : "nok 1\n"); }
MPI_Finalize();
