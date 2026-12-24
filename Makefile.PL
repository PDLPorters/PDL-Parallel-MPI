use strict;
use warnings;
use ExtUtils::MakeMaker;
use PDL::Core::Dev;

my $MPIDIR;
my @tries = qw(/usr/mpich/include /usr/local/mpich/include
	    /usr/include/mpi /usr/local/include/mpi
	    /usr/lib/mpich/include /usr/local/lib/mpich/include);
foreach (@tries) {
    next if !-e "$_/mpi.h";
    $MPIDIR = $_;
    last;
}
die "Couldn't find mpi.h, tried (@tries)";

WriteMakefile(
    'NAME'	=> 'PDL::Parallel::MPI',
    'VERSION_FROM' => 'MPI.pm',
    'LD'        => 'mpicc',
    'CC'        => 'mpicc',      
    'LIBS'	=> [''],
    'DEFINE'	=> '-DFLOAT_HACK',
    'INC'	=> &PDL_INCLUDE()." -I$MPIDIR",
    dist        => { COMPRESS => 'gzip -9 -f', SUFFIX => 'gz' },
    clean       => { FILES => 't/*.pl PI[0-9][0-9][0-9]*'}
);
