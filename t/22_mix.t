use strict;
use warnings;
use PDL;
use PDL::Parallel::MPI;
use Test::More;
use Test::PDL;

mpirun(2);

MPI_Init();
my $rank = MPI_Comm_rank();
my $pi = pdl(3.1);
my $message;
if ($rank == 0) {
  MPI_Send($pi,1,0,MPI_COMM_WORLD);
} else {
  $message = zeroes(1);
  $message->receive(0);
  print "pi is $message\n";
}
MPI_Finalize();

exit if $rank == 0;
is_pdl $message, pdl([3.1]);
done_testing();
