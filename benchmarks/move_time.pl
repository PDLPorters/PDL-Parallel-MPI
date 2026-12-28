use PDL;
use PDL::Parallel::MPI;
MPI_Init();
$how_many=18;
$nk= 10;
$rank = MPI_Comm_rank();
$ts=sequence($how_many);
$test_sizes = 2 ** $ts;

$dataset = zeroes($nk,$how_many);

foreach $i (0 .. $nk-1) 
{
	foreach $k (0 .. $how_many -1) 
	{
		$pdl = $rank * ones(  $test_sizes->at($k));
		MPI_Barrier(MPI_COMM_WORLD);
		$start = MPI_Wtime();
		MPI_Send($pdl,0,42)   if $rank == 1;
		MPI_Recv($pdl,1,42)   if $rank == 0;
		$finish = MPI_Wtime() - $start;
		$dataset->slice("$i,$k") .= $finish;
	}
}

$dataset->print_ascii if $rank == 0;
MPI_Send($dataset,0,42)   if $rank == 1;
MPI_Recv($dataset,1,42)   if $rank == 0;
print "\n" if $rank == 0;
$dataset->print_ascii if $rank == 0;

MPI_Finalize();

sub PDL::print_ascii {
	use strict;
	my $pdl=shift;
	for my $row (0 .. $pdl->getdim(1)-1) {
		for my $column (0 .. $pdl->getdim(0)-1) {
			printf "%f ", $pdl->at($column,$row);
		}
		print "\n";
	}
}
