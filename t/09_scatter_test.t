use strict;
use warnings;

print "1..1\n" if not @ARGV;
use PDL;
use PDL::Parallel::MPI;
mpirun(4);

MPI_Init();
my $rank = MPI_Comm_rank();
my $a= sequence(4,4);
print "rank=$rank a=$a\n" if $rank == 0;
my $b=$a->scatter;
print "rank=$rank b=$b\n";
print "ok 1\n"  if $rank == 3 && $b->at(3) == 15 ;
print "nok 1\n" if $rank == 3 && $b->at(3) != 15 ;
MPI_Finalize();
