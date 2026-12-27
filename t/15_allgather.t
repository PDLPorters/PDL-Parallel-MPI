use strict;
use warnings;

use PDL;
use PDL::Parallel::MPI;

mpirun(4);

MPI_Init();
my $rank = MPI_Comm_rank();
my $a=($rank+1) * sequence(4);

my $b = $a->allgather();
if ($rank == 1) {
  print "after 1 rank = $rank, b=$b";
  print $b->at(1,3) == 4 ? "ok 1\n" : "nok 1\n";
}

my $c = zeroes(16);
$a->allgather(
  dest	=> $c
);
if ($rank == 1) {
  print "after 2 rank = $rank, c=$c\n";
  print $c->at(14) == 8 ? "ok 2\n" : "nok 2\n";
}

MPI_Finalize();

exit if $rank != 0;
print "1..2\n";
