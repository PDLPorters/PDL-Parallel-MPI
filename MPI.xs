/*
	This file used to generate backend for PDL::Parallel::MPI.

	Much of this code is copied from or based off of
	the perl module Parallel::MPI-0.03 by Josh Wilmes
	and Chris Stevens.  Used with permission.

	This file also borrows heavily from perl::PDL::CallExt.xs.

	Everything else:
		Darin McGill
		darin@uclink4.berkeley.edu
		4/21/2002
 */
#include "EXTERN.h"
#include "perl.h"
#include "XSUB.h"
#include <mpi.h>

/*#define  ARGV_DEBUG*/

void MPIpm_errhandler(char* func, int mpi_errno) {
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

MPI_Op opmap(char * op)
{
  dTHX;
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

MPI_Datatype pdl_mpi_typemap(int pdl_datatype)
{
  dTHX;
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
	PREINIT:
		int retval;
	CODE:
		retval = MPI_Send(p->data,p->nvals, pdl_mpi_typemap(p->datatype),dest,tag,comm);
		MPIpm_errhandler("&PDL::Parallel::MPI::MPI_Send",retval);

void
MPI_Recv(pdl *p,int source,int tag=0,MPI_Comm comm=MPI_COMM_WORLD)
	PREINIT:
		int retval;
		MPI_Status status;
	PPCODE:
		retval =
		MPI_Recv(p->data,p->nvals, pdl_mpi_typemap(p->datatype),
				source,tag,comm,&status);
		MPIpm_errhandler("&PDL::Parallel::MPI::MPI_Recv",retval);
		int bytes = 0;
		MPI_Get_count(&status, MPI_BYTE, &bytes);
		XPUSHs(sv_2mortal(newSViv(bytes)));
		XPUSHs(sv_2mortal(newSViv(status.MPI_SOURCE)));
		XPUSHs(sv_2mortal(newSViv(status.MPI_TAG)));
		XPUSHs(sv_2mortal(newSViv(status.MPI_ERROR)));

void
MPI_Bcast(pdl * p,int root=0, MPI_Comm comm = MPI_COMM_WORLD)
	PREINIT:
		int retval;
	CODE:
		retval =
		MPI_Bcast(p->data,p->nvals, pdl_mpi_typemap(p->datatype),root,comm);
		MPIpm_errhandler("&PDL::Parallel::MPI::MPI_Bcast",retval);

void
MPI_Scatter(SV * source_sv, pdl * dest_pdl, int root=0, MPI_Comm comm = MPI_COMM_WORLD)
	PREINIT:
		int rank;
		pdl * source_pdl;
		int err_code;
		void * source_data;
		MPI_Datatype sendtype;
	CODE:
        MPIpm_errhandler("MPI_Comm_rank", MPI_Comm_rank(comm,&rank));
		if (rank == root) {
			source_pdl=PDL->SvPDLV(source_sv);
			source_data = source_pdl->data;
			sendtype=pdl_mpi_typemap(source_pdl->datatype);
		} else {
			/* MPI documentation says sendtype is signifigant only at
			 * root.  MPI documentation lies.  This is a silly hack
			 * to get around the problem.  email me if you know of a better
			 * work around.
			 */
			sendtype= pdl_mpi_typemap(dest_pdl->datatype);
		}
		err_code = MPI_Scatter(
			 source_data, dest_pdl->nvals, sendtype,
			 dest_pdl->data,   dest_pdl->nvals, pdl_mpi_typemap(dest_pdl->datatype),
				root, comm);
		MPIpm_errhandler("&PDL::Parallel::MPI::MPI_Scatter", err_code);

void
MPI_Gather(pdl * source_pdl, SV * dest_sv, int root=0, MPI_Comm comm = MPI_COMM_WORLD)
	PREINIT:
		int rank;
		pdl * dest_pdl;
		int err_code;
		void * dest_data;
		int dest_count;
		MPI_Datatype desttype;
	CODE:
        MPIpm_errhandler("MPI_Comm_rank", MPI_Comm_rank(comm,&rank));
		if (rank == root) {
			dest_pdl=PDL->SvPDLV(dest_sv);
			dest_data = dest_pdl->data;
			desttype=pdl_mpi_typemap(dest_pdl->datatype);
		} else {
			/* see comment in scatter */
			desttype=pdl_mpi_typemap(source_pdl->datatype);
		}
		err_code = MPI_Gather(
			 source_pdl->data, source_pdl->nvals, pdl_mpi_typemap(source_pdl->datatype),
			 dest_data,  source_pdl->nvals , desttype,
				root, comm);
		MPIpm_errhandler("&PDL::Parallel::MPI::MPI_Gather", err_code);

void
MPI_Allgather(pdl * source_pdl, pdl * dest_pdl,  MPI_Comm comm = MPI_COMM_WORLD)
	PREINIT:
		int err_code;
	CODE:
		err_code = MPI_Allgather(
			 source_pdl->data, source_pdl->nvals, pdl_mpi_typemap(source_pdl->datatype),
			 dest_pdl->data,   source_pdl->nvals, pdl_mpi_typemap(dest_pdl->datatype),
			 comm);
		MPIpm_errhandler("&PDL::Parallel::MPI::MPI_Allgather", err_code);

void
MPI_Alltoall(pdl * source_pdl, pdl * dest_pdl,  MPI_Comm comm = MPI_COMM_WORLD)
	PREINIT:
		int err_code;
		int comm_size;
		int send_count, recv_count;
	CODE:
        MPIpm_errhandler("MPI_Comm_size",  MPI_Comm_size(comm,&comm_size));
		send_count = ((double) source_pdl->nvals) / comm_size;
		recv_count = ((double) dest_pdl->nvals) / comm_size;
		err_code = MPI_Alltoall(
			 source_pdl->data, send_count, pdl_mpi_typemap(source_pdl->datatype),
			 dest_pdl->data,   recv_count, pdl_mpi_typemap(dest_pdl->datatype),
			 comm);
		MPIpm_errhandler("&PDL::Parallel::MPI::MPI_Alltoall", err_code);

void
MPI_Reduce(pdl * source_pdl, SV * dest_sv, char * op="+", int root=0,  MPI_Comm comm=MPI_COMM_WORLD)
	PREINIT:
		pdl * dest_pdl;
		int err_code;
		int rank;
		void * dest_data;
	CODE:
        MPIpm_errhandler("MPI_Comm_rank", MPI_Comm_rank(comm,&rank));
		if (rank == root) {
			dest_pdl = PDL->SvPDLV(dest_sv);
			dest_data = dest_pdl->data;
		}
		err_code = MPI_Reduce(
			 source_pdl->data,
			 dest_data,
			 source_pdl->nvals,
			 pdl_mpi_typemap(source_pdl->datatype),
			 opmap(op),
			 root, comm);
		MPIpm_errhandler("&PDL::Parallel::MPI::MPI_Reduce", err_code);

void
MPI_Allreduce(pdl * source_pdl, pdl * dest_pdl, char * op="+",  MPI_Comm comm=MPI_COMM_WORLD)
	PREINIT:
		int err_code;
	CODE:
		err_code = MPI_Allreduce(
			 source_pdl->data,
			 dest_pdl->data,
			 source_pdl->nvals,
			 pdl_mpi_typemap(source_pdl->datatype),
			 opmap(op),
			 comm);
		MPIpm_errhandler("&PDL::Parallel::MPI::MPI_Allreduce", err_code);

void
MPI_Scan(pdl * source_pdl, pdl * dest_pdl, char * op="+",  MPI_Comm comm=MPI_COMM_WORLD)
	PREINIT:
		int err_code;
	CODE:
		err_code = MPI_Scan(
			 source_pdl->data,
			 dest_pdl->data,
			 source_pdl->nvals,
			 pdl_mpi_typemap(source_pdl->datatype),
			 opmap(op),
			 comm);
		MPIpm_errhandler("&PDL::Parallel::MPI::MPI_Scan", err_code);

void
MPI_Reduce_scatter(pdl * source_pdl, pdl * dest_pdl, pdl * recv_count_pdl, char * op="+",  MPI_Comm comm=MPI_COMM_WORLD)
	PREINIT:
		int err_code;
	CODE:
		if (recv_count_pdl->datatype != PDL_L) croak("recv_count must be of type PDL_L\n");
		err_code = MPI_Reduce_scatter(
			 source_pdl->data,
			 dest_pdl->data,
			 recv_count_pdl->data,
			 pdl_mpi_typemap(source_pdl->datatype),
			 opmap(op),
			 comm);
		MPIpm_errhandler("PDL::Parallel::MPI_Reduce_scatter", err_code);

int
MPI_Comm_size(MPI_Comm comm=MPI_COMM_WORLD)
      CODE:
        MPIpm_errhandler("MPI_Comm_size",  MPI_Comm_size(comm,&RETVAL));
      OUTPUT:
        RETVAL

MPI_Request *
MPI_Isend(pdl *p,int dest,int tag=0,MPI_Comm comm=MPI_COMM_WORLD)
	PREINIT:
		int err_code;
		MPI_Request * request;
	CODE:
		request = malloc(sizeof (MPI_Request));
		err_code = MPI_Isend(
			p->data, p->nvals, pdl_mpi_typemap(p->datatype),
			dest, tag,comm,request);
		MPIpm_errhandler("&PDL::Parallel::MPI::MPI_Isend",err_code);
		RETVAL=request;
	OUTPUT:
		RETVAL

MPI_Request *
MPI_Irecv(pdl *p,int source,int tag=0,MPI_Comm comm=MPI_COMM_WORLD)
	PREINIT:
		int retval;
		MPI_Request * request;
	CODE:
		request = malloc(sizeof (MPI_Request));
		retval = MPI_Irecv(
			p->data, p->nvals, pdl_mpi_typemap(p->datatype),
			source, tag,comm,request);
		MPIpm_errhandler("&PDL::Parallel::MPI::MPI_Irecv",retval);
		RETVAL=request;
	OUTPUT:
		RETVAL

void
MPI_Wait(MPI_Request * request)
	PPCODE:
		MPI_Status status;
		MPIpm_errhandler("&PDL::Parallel::MPI::MPI_Wait",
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
		MPIpm_errhandler("&PDL::Parallel::MPI::MPI_Test",
			MPI_Test(  (MPI_Request *)  request,&ret,&status));
		XPUSHs(sv_2mortal(newSViv(ret)));
		int bytes = 0;
		MPI_Get_count(&status, MPI_BYTE, &bytes);
		XPUSHs(sv_2mortal(newSViv(bytes)));
		XPUSHs(sv_2mortal(newSViv(status.MPI_SOURCE)));
		XPUSHs(sv_2mortal(newSViv(status.MPI_TAG)));
		XPUSHs(sv_2mortal(newSViv(status.MPI_ERROR)));

int
MPI_Comm_rank(comm=MPI_COMM_WORLD)
	MPI_Comm	comm
      CODE:
        MPIpm_errhandler("MPI_Comm_rank", MPI_Comm_rank(comm,&RETVAL));
      OUTPUT:
        RETVAL

void
MPI_Init()
      CODE:
        MPIpm_errhandler("MPI_Init", MPI_Init(NULL, NULL));
        MPI_Comm_set_errhandler(MPI_COMM_WORLD, MPI_ERRORS_RETURN);

void
MPI_Finalize()
    PREINIT:
	int rc;
    CODE:
	rc = MPI_Finalize();
        MPIpm_errhandler("MPI_Finalize",rc);

int
MPI_Barrier(comm=MPI_COMM_WORLD)
	MPI_Comm	comm
     CODE:
        MPIpm_errhandler("MPI_Barrier",MPI_Barrier(comm));

double
MPI_Wtime()

double
MPI_Wtick()

int
MPI_Initialized()
      PREINIT:
        int flag;
      CODE:
        MPIpm_errhandler("MPI_Initialized",  MPI_Initialized(&flag));
	RETVAL = flag;
      OUTPUT:
        RETVAL

void
MPI_Abort(comm, errorcode)
	MPI_Comm	comm
	int	errorcode
      CODE:
	MPIpm_errhandler("MPI_Abort", MPI_Abort(comm,errorcode));

void
MPI_Sendrecv(pdl * send_pdl, int dest, int sendtag, pdl * recv_pdl, int source, int recvtag, MPI_Comm comm=MPI_COMM_WORLD)
	PREINIT:
		int err_code;
		MPI_Status status;
	CODE:
		err_code = MPI_Sendrecv(
			 send_pdl->data,
			 send_pdl->nvals,
			 pdl_mpi_typemap(send_pdl->datatype),
			 dest,
			 sendtag,
			 recv_pdl->data,
			 recv_pdl->nvals,
			 pdl_mpi_typemap(recv_pdl->datatype),
			 source,
			 recvtag,
			 comm,
                         &status);
		MPIpm_errhandler("&PDL::Parallel::MPI::MPI_Sendrecv", err_code);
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
