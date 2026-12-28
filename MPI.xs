/*
	This file borrows from PDL::CallExt.xs.
	Everything else:
		Darin McGill
		darin@uclink4.berkeley.edu
		4/21/2002
 */
#define PERL_NO_GET_CONTEXT
#include "EXTERN.h"
#include "perl.h"
#include "XSUB.h"
#include <mpi.h>

void MPIpm_errhandler(pTHX_ char* func, int mpi_errno) {
  char buf[1024];
  SV *sv_errno, *sv_errstr;
  switch (mpi_errno) {
  case MPI_SUCCESS:
    return;
  case MPI_ERR_BUFFER:
    sprintf(buf,"%s: MPI_ERR_BUFFER: Invald buffer pointer",func);
    break;
  case MPI_ERR_COUNT:
    sprintf(buf,"%s: MPI_ERR_COUNT: Invalid count argument",func);
    break;
  case MPI_ERR_TYPE:
    sprintf(buf,"%s: MPI_ERR_TYPE: Invalid datatype argument",func);
    break;
  case MPI_ERR_TAG:
    sprintf(buf,"%s: MPI_ERR_TAG: Invalid tag argument",func);
    break;
  case MPI_ERR_COMM:
    sprintf(buf,"%s: MPI_ERR_COMM: Invalid Communicator",func);
    break;
  case MPI_ERR_RANK:
    sprintf(buf,"%s: MPI_ERR_RANK: Invalid rank",func);
    break;
  case MPI_ERR_ROOT:
    sprintf(buf,"%s: MPI_ERR_ROOT: Invalid root",func);
    break;
  case MPI_ERR_GROUP:
    sprintf(buf,"%s: MPI_ERR_GROUP: Null group passed to function",func);
    break;
  case MPI_ERR_OP:
    sprintf(buf,"%s: MPI_ERR_OP: Invalid operation",func);
    break;
  case MPI_ERR_TOPOLOGY:
    sprintf(buf,"%s: MPI_ERR_TOPOLOGY: Invalid topology",func);
    break;
  case MPI_ERR_DIMS:
    sprintf(buf,"%s: MPI_ERR_DIMS: Invalid dimension argument",func);
    break;
  case MPI_ERR_ARG:
    sprintf(buf,"%s: MPI_ERR_ARG: Invalid argument",func);
    break;
  case MPI_ERR_UNKNOWN:
    sprintf(buf,"%s: MPI_ERR_UNKNOWN: Unknown error",func);
    break;
  case MPI_ERR_TRUNCATE:
    sprintf(buf,"%s: MPI_ERR_TRUNCATE: message truncated on receive",func);
    break;
  case MPI_ERR_OTHER:
    sprintf(buf,"%s: MPI_ERR_OTHER: other error",func);
    break;
  case MPI_ERR_INTERN:
    sprintf(buf,"%s: MPI_ERR_INTERN: internal error code",func);
    break;
  case MPI_ERR_IN_STATUS:
    sprintf(buf,"%s: MPI_ERR_IN_STATUS: look in status for error value",func);
    break;
  case MPI_ERR_PENDING:
    sprintf(buf,"%s: MPI_ERR_PENDING: pending request",func);
    break;
  case MPI_ERR_REQUEST:
    sprintf(buf,"%s: MPI_ERR_REQUEST: illegal mpi_request handle",func);
    break;
  default:
    sprintf(buf,"%s: MPI Error %d occurred",func,errno);
    break;
  }
  sv_errno = perl_get_sv("$MPI:errno", TRUE);
  sv_errstr = perl_get_sv("$MPI:errstr", TRUE);
  sv_setiv(sv_errno,mpi_errno);
  sv_setpv(sv_errstr,buf);
  if (SvTRUE(perl_get_sv("$MPI::exceptions", TRUE))) {
    die("%s", buf);
  }
}

#include "pdl.h"
#include "pdlcore.h"
#include <string.h>

static Core* PDL; /* Structure hold core C functions */
SV* CoreSV;       /* Get's pointer to perl var holding core structure */

MPI_Op opmap(pTHX_ char * op)
{
  if (! strcmp(op,"+"))	return MPI_SUM;
  if (! strcmp(op,"*"))	return MPI_PROD;
  if (! strcmp(op,"max"))	return MPI_MAX;
  if (! strcmp(op,"min"))	return MPI_MIN;
  if (! strcmp(op,"&"))	return MPI_BAND;
  if (! strcmp(op,"|"))	return MPI_BOR;
  if (! strcmp(op,"^"))	return MPI_BXOR;
  if (! strcmp(op,"and"))	return MPI_LAND;
  if (! strcmp(op,"or"))	return MPI_LOR;
  if (! strcmp(op,"xor"))	return MPI_LXOR;
  croak("PDL::Parallel::MPI: unknown operator '%s'", op);
}

MPI_Datatype pdl_mpi_typemap(pTHX_ int pdl_datatype)
{
  switch (pdl_datatype)
  {
    case PDL_SB:  return MPI_INT8_T;
    case PDL_B:   return MPI_UINT8_T;
    case PDL_S:   return MPI_INT16_T;
    case PDL_US:  return MPI_UINT16_T;
    case PDL_L:   return MPI_INT32_T;
    case PDL_UL:  return MPI_UINT32_T;
    case PDL_IND: croak("use of PDL_IND forbidden, use e.g. longlong"); break;
    case PDL_LL:  return MPI_INT64_T;
    case PDL_ULL: return MPI_UINT64_T;
    case PDL_F:   return MPI_FLOAT;
    case PDL_D:   return MPI_DOUBLE;
    case PDL_LD:  return MPI_LONG_DOUBLE;
    case PDL_CF:  return MPI_C_FLOAT_COMPLEX;
    case PDL_CD:  return MPI_C_DOUBLE_COMPLEX;
    case PDL_CLD: return MPI_C_LONG_DOUBLE_COMPLEX;
    default: break;
  }
  croak("pdl_mpi_typemap problem, was given PDL dtype %d\n", pdl_datatype);
}

MODULE = PDL::Parallel::MPI		PACKAGE = PDL::Parallel::MPI
PROTOTYPES: DISABLE

BOOT:
  /* Get pointer to structure of core shared C routines */
  CoreSV = perl_get_sv("PDL::SHARE",FALSE);  /* SV* value */
  if (CoreSV==NULL)
    croak("This module requires use of PDL::Core first");
  PDL = (Core*) (void*) SvIV( CoreSV );  /* Core* value */
  HV *stash = gv_stashpv("PDL::Parallel::MPI", GV_ADD);
#include "mpi_const.inc"

void
MPI_Send(pdl *p,int dest,int tag=0,MPI_Comm comm=MPI_COMM_WORLD)
CODE:
  PDL->barf_if_error(PDL->make_physical(p));
  MPIpm_errhandler(aTHX_ "&PDL::Parallel::MPI::MPI_Send",
    MPI_Send(p->data,p->nvals, pdl_mpi_typemap(aTHX_ p->datatype),dest,tag,comm));

void
MPI_Recv(pdl *p,int source,int tag=0,MPI_Comm comm=MPI_COMM_WORLD)
PREINIT:
  MPI_Status status;
PPCODE:
  PDL->barf_if_error(PDL->make_physical(p));
  MPIpm_errhandler(aTHX_ "&PDL::Parallel::MPI::MPI_Recv",
    MPI_Recv(p->data,p->nvals, pdl_mpi_typemap(aTHX_ p->datatype),
                  source,tag,comm,&status));
  int bytes = 0;
  MPI_Get_count(&status, MPI_BYTE, &bytes);
  XPUSHs(sv_2mortal(newSViv(bytes)));
  XPUSHs(sv_2mortal(newSViv(status.MPI_SOURCE)));
  XPUSHs(sv_2mortal(newSViv(status.MPI_TAG)));
  XPUSHs(sv_2mortal(newSViv(status.MPI_ERROR)));

void
MPI_Bcast(pdl * p,int root=0, MPI_Comm comm = MPI_COMM_WORLD)
CODE:
  PDL->barf_if_error(PDL->make_physical(p));
  MPIpm_errhandler(aTHX_ "&PDL::Parallel::MPI::MPI_Bcast",
    MPI_Bcast(p->data,p->nvals, pdl_mpi_typemap(aTHX_ p->datatype),root,comm));

void
MPI_Scatter(SV * source_sv, pdl * dest_pdl, int root=0, MPI_Comm comm = MPI_COMM_WORLD)
PREINIT:
  int rank;
  pdl * source_pdl;
  void * source_data;
  MPI_Datatype sendtype;
CODE:
  PDL->barf_if_error(PDL->make_physical(dest_pdl));
  MPIpm_errhandler(aTHX_ "MPI_Comm_rank", MPI_Comm_rank(comm,&rank));
  if (rank == root) {
    source_pdl=PDL->SvPDLV(source_sv);
    PDL->barf_if_error(PDL->make_physical(source_pdl));
    source_data = source_pdl->data;
    sendtype=pdl_mpi_typemap(aTHX_ source_pdl->datatype);
  } else {
    /* MPI documentation says sendtype is signifigant only at
     * root.  MPI documentation lies.  This is a silly hack
     * to get around the problem.  email me if you know of a better
     * work around.
     */
    sendtype= pdl_mpi_typemap(aTHX_ dest_pdl->datatype);
  }
  MPIpm_errhandler(aTHX_ "&PDL::Parallel::MPI::MPI_Scatter",
    MPI_Scatter(
      source_data, dest_pdl->nvals, sendtype,
      dest_pdl->data, dest_pdl->nvals, pdl_mpi_typemap(aTHX_ dest_pdl->datatype),
      root, comm));

void
MPI_Gather(pdl * source_pdl, SV * dest_sv, int root=0, MPI_Comm comm = MPI_COMM_WORLD)
PREINIT:
  int rank;
  pdl * dest_pdl;
  void * dest_data;
  int dest_count;
  MPI_Datatype desttype;
CODE:
  PDL->barf_if_error(PDL->make_physical(source_pdl));
  MPIpm_errhandler(aTHX_ "MPI_Comm_rank", MPI_Comm_rank(comm,&rank));
  if (rank == root) {
    dest_pdl=PDL->SvPDLV(dest_sv);
    PDL->barf_if_error(PDL->make_physical(dest_pdl));
    dest_data = dest_pdl->data;
    desttype=pdl_mpi_typemap(aTHX_ dest_pdl->datatype);
  } else {
    /* see comment in scatter */
    desttype=pdl_mpi_typemap(aTHX_ source_pdl->datatype);
  }
  MPIpm_errhandler(aTHX_ "&PDL::Parallel::MPI::MPI_Gather",
    MPI_Gather(
      source_pdl->data, source_pdl->nvals, pdl_mpi_typemap(aTHX_ source_pdl->datatype),
      dest_data, source_pdl->nvals, desttype,
      root, comm));

void
MPI_Allgather(pdl * source_pdl, pdl * dest_pdl, MPI_Comm comm = MPI_COMM_WORLD)
CODE:
  PDL->barf_if_error(PDL->make_physical(source_pdl));
  PDL->barf_if_error(PDL->make_physical(dest_pdl));
  MPIpm_errhandler(aTHX_ "&PDL::Parallel::MPI::MPI_Allgather",
    MPI_Allgather(
      source_pdl->data, source_pdl->nvals, pdl_mpi_typemap(aTHX_ source_pdl->datatype),
      dest_pdl->data, source_pdl->nvals, pdl_mpi_typemap(aTHX_ dest_pdl->datatype),
      comm));

void
MPI_Alltoall(pdl * source_pdl, pdl * dest_pdl, MPI_Comm comm = MPI_COMM_WORLD)
PREINIT:
  int comm_size, send_count, recv_count;
CODE:
  PDL->barf_if_error(PDL->make_physical(source_pdl));
  PDL->barf_if_error(PDL->make_physical(dest_pdl));
  MPIpm_errhandler(aTHX_ "MPI_Comm_size", MPI_Comm_size(comm,&comm_size));
  send_count = ((double) source_pdl->nvals) / comm_size;
  recv_count = ((double) dest_pdl->nvals) / comm_size;
  MPIpm_errhandler(aTHX_ "&PDL::Parallel::MPI::MPI_Alltoall", MPI_Alltoall(
    source_pdl->data, send_count, pdl_mpi_typemap(aTHX_ source_pdl->datatype),
    dest_pdl->data, recv_count, pdl_mpi_typemap(aTHX_ dest_pdl->datatype),
    comm));

void
MPI_Reduce(pdl * source_pdl, SV * dest_sv, char * op="+", int root=0, MPI_Comm comm=MPI_COMM_WORLD)
PREINIT:
  pdl * dest_pdl;
  int rank;
  void * dest_data;
CODE:
  PDL->barf_if_error(PDL->make_physical(source_pdl));
  MPIpm_errhandler(aTHX_ "MPI_Comm_rank", MPI_Comm_rank(comm,&rank));
  if (rank == root) {
    dest_pdl = PDL->SvPDLV(dest_sv);
    PDL->barf_if_error(PDL->make_physical(dest_pdl));
    dest_data = dest_pdl->data;
  }
  MPIpm_errhandler(aTHX_ "&PDL::Parallel::MPI::MPI_Reduce",
    MPI_Reduce(
      source_pdl->data,
      dest_data,
      source_pdl->nvals,
      pdl_mpi_typemap(aTHX_ source_pdl->datatype),
      opmap(aTHX_ op),
      root, comm));

void
MPI_Allreduce(pdl * source_pdl, pdl * dest_pdl, char * op="+", MPI_Comm comm=MPI_COMM_WORLD)
CODE:
  PDL->barf_if_error(PDL->make_physical(source_pdl));
  PDL->barf_if_error(PDL->make_physical(dest_pdl));
  MPIpm_errhandler(aTHX_ "&PDL::Parallel::MPI::MPI_Allreduce",
    MPI_Allreduce(
      source_pdl->data,
      dest_pdl->data,
      source_pdl->nvals,
      pdl_mpi_typemap(aTHX_ source_pdl->datatype),
      opmap(aTHX_ op),
      comm));

void
MPI_Scan(pdl * source_pdl, pdl * dest_pdl, char * op="+", MPI_Comm comm=MPI_COMM_WORLD)
CODE:
  PDL->barf_if_error(PDL->make_physical(source_pdl));
  PDL->barf_if_error(PDL->make_physical(dest_pdl));
  MPIpm_errhandler(aTHX_ "&PDL::Parallel::MPI::MPI_Scan",
    MPI_Scan(
      source_pdl->data,
      dest_pdl->data,
      source_pdl->nvals,
      pdl_mpi_typemap(aTHX_ source_pdl->datatype),
      opmap(aTHX_ op),
      comm));

void
MPI_Reduce_scatter(pdl *source_pdl, pdl *dest_pdl, pdl *recv_count_pdl=NULL, char *op="+", MPI_Comm comm=MPI_COMM_WORLD)
PREINIT:
  int *recvcounts = NULL, comm_size = 0;
CODE:
  PDL->barf_if_error(PDL->make_physical(source_pdl));
  PDL->barf_if_error(PDL->make_physical(dest_pdl));
  MPIpm_errhandler(aTHX_ "MPI_Comm_size", MPI_Comm_size(comm,&comm_size));
  if (recv_count_pdl) {
    PDL->barf_if_error(PDL->make_physical(recv_count_pdl));
    if (recv_count_pdl->nvals != 0) {
      if (recv_count_pdl->nvals < comm_size)
        croak("recv_count needed at least %d elements but has %td",
          comm_size, recv_count_pdl->nvals);
      if (recv_count_pdl->datatype != PDL_L)
        croak("recv_count must be of type PDL_L");
      recvcounts = (PDL_Long *)recv_count_pdl->data; /* let compiler check */
    }
  }
  if (!recvcounts) {
    SV *counts_sv = sv_2mortal(newSV(comm_size * sizeof(int)));
    recvcounts = (int *)SvPVX(counts_sv);
    PDL_Indx base = source_pdl->nvals / comm_size;
    PDL_Indx rem  = source_pdl->nvals % comm_size;
    int i;
    for (i = 0; i < comm_size; i++)
      recvcounts[i] = base + (i < rem ? 1 : 0);
  }
  MPIpm_errhandler(aTHX_ "PDL::Parallel::MPI_Reduce_scatter",
    MPI_Reduce_scatter(
      source_pdl->data,
      dest_pdl->data,
      recvcounts,
      pdl_mpi_typemap(aTHX_ source_pdl->datatype),
      opmap(aTHX_ op),
      comm));

int
MPI_Comm_size(MPI_Comm comm=MPI_COMM_WORLD)
CODE:
  MPIpm_errhandler(aTHX_ "MPI_Comm_size", MPI_Comm_size(comm,&RETVAL));
OUTPUT:
  RETVAL

MPI_Request *
MPI_Isend(pdl *p,int dest,int tag=0,MPI_Comm comm=MPI_COMM_WORLD)
CODE:
  PDL->barf_if_error(PDL->make_physical(p));
  RETVAL = malloc(sizeof (MPI_Request));
  MPIpm_errhandler(aTHX_ "&PDL::Parallel::MPI::MPI_Isend",
    MPI_Isend(
      p->data, p->nvals, pdl_mpi_typemap(aTHX_ p->datatype),
      dest, tag, comm, RETVAL));
OUTPUT:
  RETVAL

MPI_Request *
MPI_Irecv(pdl *p,int source,int tag=0,MPI_Comm comm=MPI_COMM_WORLD)
CODE:
  PDL->barf_if_error(PDL->make_physical(p));
  RETVAL = malloc(sizeof (MPI_Request));
  MPIpm_errhandler(aTHX_ "&PDL::Parallel::MPI::MPI_Irecv",
    MPI_Irecv(
      p->data, p->nvals, pdl_mpi_typemap(aTHX_ p->datatype),
      source, tag,comm,RETVAL));
OUTPUT:
  RETVAL

void
MPI_Wait(MPI_Request * request)
	PPCODE:
		MPI_Status status;
		MPIpm_errhandler(aTHX_ "&PDL::Parallel::MPI::MPI_Wait",
			MPI_Wait(  (MPI_Request *)  request,&status));
		int bytes = 0;
		MPI_Get_count(&status, MPI_BYTE, &bytes);
		XPUSHs(sv_2mortal(newSViv(bytes)));
		XPUSHs(sv_2mortal(newSViv(status.MPI_SOURCE)));
		XPUSHs(sv_2mortal(newSViv(status.MPI_TAG)));
		XPUSHs(sv_2mortal(newSViv(status.MPI_ERROR)));

void
MPI_Test(MPI_Request * request)
	PPCODE:
                int ret;
		MPI_Status status;
		MPIpm_errhandler(aTHX_ "&PDL::Parallel::MPI::MPI_Test",
			MPI_Test(  (MPI_Request *)  request,&ret,&status));
		XPUSHs(sv_2mortal(newSViv(ret)));
		int bytes = 0;
		MPI_Get_count(&status, MPI_BYTE, &bytes);
		XPUSHs(sv_2mortal(newSViv(bytes)));
		XPUSHs(sv_2mortal(newSViv(status.MPI_SOURCE)));
		XPUSHs(sv_2mortal(newSViv(status.MPI_TAG)));
		XPUSHs(sv_2mortal(newSViv(status.MPI_ERROR)));

int
MPI_Comm_rank(MPI_Comm comm=MPI_COMM_WORLD)
CODE:
  MPIpm_errhandler(aTHX_ "MPI_Comm_rank", MPI_Comm_rank(comm,&RETVAL));
OUTPUT:
  RETVAL

void
MPI_Init()
      CODE:
        MPIpm_errhandler(aTHX_ "MPI_Init", MPI_Init(NULL, NULL));
        MPI_Comm_set_errhandler(MPI_COMM_WORLD, MPI_ERRORS_RETURN);

void
MPI_Finalize()
CODE:
  MPIpm_errhandler(aTHX_ "MPI_Finalize", MPI_Finalize());

int
MPI_Barrier(MPI_Comm comm=MPI_COMM_WORLD)
CODE:
  MPIpm_errhandler(aTHX_ "MPI_Barrier",MPI_Barrier(comm));

double
MPI_Wtime()

double
MPI_Wtick()

int
MPI_Initialized()
CODE:
  MPIpm_errhandler(aTHX_ "MPI_Initialized", MPI_Initialized(&RETVAL));
OUTPUT:
  RETVAL

void
MPI_Abort(MPI_Comm comm, int errorcode)
CODE:
  MPIpm_errhandler(aTHX_ "MPI_Abort", MPI_Abort(comm,errorcode));

void
MPI_Sendrecv(pdl * send_pdl, int dest, int sendtag, pdl * recv_pdl, int source, int recvtag, MPI_Comm comm=MPI_COMM_WORLD)
PREINIT:
  MPI_Status status;
CODE:
  PDL->barf_if_error(PDL->make_physical(send_pdl));
  PDL->barf_if_error(PDL->make_physical(recv_pdl));
  MPIpm_errhandler(aTHX_ "&PDL::Parallel::MPI::MPI_Sendrecv", MPI_Sendrecv(
           send_pdl->data,
           send_pdl->nvals,
           pdl_mpi_typemap(aTHX_ send_pdl->datatype),
           dest,
           sendtag,
           recv_pdl->data,
           recv_pdl->nvals,
           pdl_mpi_typemap(aTHX_ recv_pdl->datatype),
           source,
           recvtag,
           comm,
           &status));
  int bytes = 0;
  MPI_Get_count(&status, MPI_BYTE, &bytes);
  XPUSHs(sv_2mortal(newSViv(bytes)));
  XPUSHs(sv_2mortal(newSViv(status.MPI_SOURCE)));
  XPUSHs(sv_2mortal(newSViv(status.MPI_TAG)));
  XPUSHs(sv_2mortal(newSViv(status.MPI_ERROR)));

MODULE = PDL::Parallel::MPI		PACKAGE = MPI_RequestPtr
PROTOTYPES: DISABLE

void
DESTROY(MPI_Request *req)
  CODE:
    free(req);
