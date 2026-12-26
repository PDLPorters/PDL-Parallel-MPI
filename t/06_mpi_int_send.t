use strict;
use warnings;

BEGIN {
	unless (@ARGV) {
		print "1..2\n";
		my $ret = system("mpirun -np 2 $0 yes");
		print ($ret ? "nok 2\n" : "ok 2\n") ;
		exit;
	}
}


$|=1;
use PDL;
use PDL::Parallel::MPI;

MPI_Init();

my $my_rank = MPI_Comm_rank(MPI_COMM_WORLD);
my $p = MPI_Comm_size(MPI_COMM_WORLD);

#print "pid = $$, rank = $my_rank\n";
my $tag = 0;
if ($my_rank != 0) {
    my $message = long(31337);
    my $dest = 0;
    MPI_Send($$message, $dest, $tag, MPI_COMM_WORLD);
} else {
    # my_rank == 0
    my $message = long(1);
    for $source (1..$p-1) {
	my @status = MPI_Recv($$message, $source, $tag, MPI_COMM_WORLD);
	printf("Received: \"%s\" from $source\n", $message);
	printf("Status: (" . (join ', ',@status) . ")\n");
        if($message == 31337) {
	    print "ok 1\n";
        } else {
            print "MESSAGE: $message\nnot ok 1\n";
        }
	# (count,MPI_SOURCE,MPI_TAG,MPI_ERROR)
    }
}

MPI_Finalize();

