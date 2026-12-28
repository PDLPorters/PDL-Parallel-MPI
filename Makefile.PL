use strict;
use warnings;
use ExtUtils::MakeMaker;
use PDL::Core::Dev;

my @pkgs = qw(ompi-c mpich mpi-c mpi);

my $devnull = $^O eq 'MSWin32' ? 'NUL' : '/dev/null';
my @errors;
*pkg_run = (
  `pkg-config --version 2>$devnull` ? sub {
    my ($pkg, $mode) = @_;
    chomp(my $out = `pkg-config --$mode $pkg 2>$devnull`);
    push(@errors, "'pkg-config $pkg' returned $?"), return if $?;
    $? ? () : $out;
  } :
  eval { require PkgConfig; 1 } ? sub {
    my ($pkg, $mode) = @_;
    my $o = PkgConfig->find($pkg);
    push(@errors, $o->errmsg), return if $o->errmsg;
    $mode eq 'cflags' ? scalar $o->get_cflags : scalar $o->get_ldflags;
  } :
  eval { require ExtUtils::PkgConfig; 1 } ? sub {
    my ($pkg, $mode) = @_;
    my %i = eval { ExtUtils::PkgConfig->find($pkg) };
    push(@errors, $@), return if $@;
    !%i ? () : $i{$mode};
  } :
  ()
) || die "No pkg-config backend available\n";

my ($inc, $libs);
for (@pkgs) {
    $libs = pkg_run($_, 'libs') or next;
    $inc  = pkg_run($_, 'cflags');
    last;
}
die "MPI not found via pkg-config. Errors were (@errors)\n" unless $libs;

WriteMakefile(
  NAME => 'PDL::Parallel::MPI',
  VERSION_FROM => 'MPI.pm',
  ABSTRACT_FROM => 'MPI.pm',
  MIN_PERL_VERSION => '5.016',
  CONFIGURE_REQUIRES => {
    'PDL' => '2.106',
  },
  TEST_REQUIRES => {
    'Test::More' => '0.88',
    'Test::PDL' => '0.21',
  },
  PREREQ_PM => {
    'PDL' => '2.106',
  },
  LD => 'mpicc',
  CC => 'mpicc',
  LIBS => [$libs],
  INC => PDL_INCLUDE()." $inc",
  TYPEMAPS => [PDL_TYPEMAP()],
  depend => {
    'MPI$(OBJ_EXT)' => 'mpi_const.inc',
  },
  dist => { COMPRESS => 'gzip -9 -f', SUFFIX => 'gz' },
  clean => { FILES => 'PI[0-9][0-9][0-9]* mpi_const.inc'}
);

{
package MY; # so that "SUPER" works right
sub postamble {
  my ($self) = @_;
  my $const_cmd = $self->oneliner(
    <<'EOF'
print map {
    chomp;
    my ($type, $sym) = split;
    my $sv = $type eq "IV"
      ? "newSViv((IV)$sym)"
      : qq{sv_setref_pv(newSV(0), "$type", (void *)(uintptr_t)$sym)};
    "#ifdef $sym\n  newCONSTSUB(stash, \"$sym\", $sv);\n#endif\n";
} <>;
EOF
  );
  <<EOF . ::pdldoc_add();
mpi_const.inc : constants.txt
\t$const_cmd <\$< >\$@
EOF
}
}
