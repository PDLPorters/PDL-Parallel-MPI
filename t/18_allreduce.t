use strict;
use warnings;

print "1..2\n" if not @ARGV;
use PDL;
use PDL::Parallel::MPI;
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
print "ok 1\n"  if $rank == 1 && sum($b- pdl [6,12,18,24]) == 0;
print "nok 1\n"  if $rank == 1 && sum($b- pdl [6,12,18,24]) != 0;
print "ok 2\n" if $rank == 1 && sum($c- pdl [3,6,9,12]) == 0;
print "nok 2\n" if $rank == 1 && sum($c- pdl [3,6,9,12]) != 0;

MPI_Finalize();
