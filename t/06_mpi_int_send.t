use strict;
use warnings;

use PDL;
use PDL::Parallel::MPI;
use Test::More;
use Test::PDL;

mpirun(2);

MPI_Init();

my $rank = MPI_Comm_rank(MPI_COMM_WORLD);
my $p = MPI_Comm_size(MPI_COMM_WORLD);

#print "pid = $$, rank = $rank\n";
my $tag = 0;
my $message;
if ($rank != 0) {
    $message = long(31337);
    my $dest = 0;
    MPI_Send($message, $dest, $tag, MPI_COMM_WORLD);
} else {
    $message = long(1);
    for my $source (1..$p-1) {
	my @status = MPI_Recv($message, $source, $tag, MPI_COMM_WORLD);
	printf("Received: \"%s\" from $source\n", $message);
	printf("Status: (" . (join ', ',@status) . ")\n");
    }
}

MPI_Finalize();

exit if $rank != 0;
is_pdl $message, long(31337);
done_testing();
