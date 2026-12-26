use strict;
use warnings;

print "1..1\n" if not @ARGV;
use PDL;
use PDL::Parallel::MPI;
mpirun(4);

MPI_Init();
my $rank = MPI_Comm_rank();
my $a=$rank * (sequence(4)+1);
my $b=$a->reduce_and_scatter;
print "rank = $rank, b=$b\n" ;

print "ok 1\n"   if $rank == 2 && sum($b) == 18;
print "nok 1\n"  if $rank == 2 && sum($b) != 18;

MPI_Finalize();
