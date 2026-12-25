/* This is included into MPI.xs.  It's just here to unclutter MPI.xs a bit */

int MPIpm_bufsize(MPI_Datatype datatype, int count) {
  switch (datatype) {

  case MPI_INT:
  case MPI_INTEGER:
    return count * sizeof(int);
    break;

  case MPI_DOUBLE:
    return count * sizeof(double);
    break;

#ifndef FLOAT_HACK    
  case MPI_FLOAT:
    return count * sizeof(float);
    break;
#endif

  case MPI_CHAR:
    return (count + 1) * sizeof(char);
    break;

  case MPI_STRING:
  case MPI_2COMPLEX:
  case MPI_2DOUBLE_COMPLEX:
  case MPI_2DOUBLE_PRECISION:
  case MPI_2INT:
  case MPI_2INTEGER: 
  case MPI_2REAL:
  case MPI_BYTE:
  case MPI_COMPLEX:
  case MPI_DATATYPE_NULL:
  case MPI_DOUBLE_COMPLEX:
  case MPI_DOUBLE_INT:
  case MPI_DOUBLE_PRECISION:
  case MPI_FLOAT_INT:
  case MPI_LONG:
  case MPI_LONG_DOUBLE:
  case MPI_LONG_DOUBLE_INT:
  case MPI_LONG_INT:
  case MPI_LONG_LONG_INT:
  case MPI_REAL:
  case MPI_SHORT:
  case MPI_SHORT_INT:     
  case MPI_UNSIGNED:
  case MPI_UNSIGNED_CHAR:
  case MPI_UNSIGNED_LONG:
  case MPI_UNSIGNED_SHORT:
    croak("Unsupported datatype %d in MPIpm_bufsize()", datatype);
    break;
   
  default:
    croak("Unrecognized datatype %d in MPIpm_bufsize()", datatype);
    break;
  }
  return(-1);
}

int MPIpm_packarray(void** buf, AV* array, MPI_Datatype datatype, int count) {
    int i,len=0,avl;
    SV** sv_tmp;
    char* t;

    avl = av_len(array);
    if(avl < 0) {
	*buf = NULL;
	return 0;
    }
    if(count > 0) {
	avl = count-1;
    }

    switch(datatype) {
      case MPI_STRING:
	for(i=0 ; i<=avl ; i++) {
	    sv_tmp = av_fetch(array, i, 0);
            if(sv_tmp != NULL)
		len += SvCUR(*sv_tmp)+1+sizeof(int);
	}

	t = *buf = (void*) malloc(len);

	for(i=0;i<=avl;i++) {
	    int n;
	    sv_tmp = av_fetch(array, i, 0);
	    n = htonl(SvCUR(*sv_tmp)+1);
	    memcpy(t, &n, sizeof(int));
	    memcpy(t+sizeof(int), SvPV(*sv_tmp, PL_na), SvCUR(*sv_tmp)+1);
	    t += SvCUR(*sv_tmp)+1+sizeof(int);
	}
	return(len);
	break;
      case MPI_INT:
      case MPI_INTEGER:
        len = (avl+1) * sizeof(int);
	t = *buf = (void*) malloc(len);

	for(i=0;i<=avl;i++) {
	    int n;
	    sv_tmp = av_fetch(array, i, 0);
	    n = SvIV(*sv_tmp);
	    memcpy(t, &n, sizeof(int));
	    t += sizeof(int);
	}
	return(len);
#ifndef FLOAT_HACK    
      case MPI_FLOAT:
        len = (avl+1) * sizeof(float);
	t = *buf = (void*) malloc(len);

	for(i=0;i<=avl;i++) {
	    float n;
	    sv_tmp = av_fetch(array, i, 0);
	    n = (float)SvNV(*sv_tmp);
	    memcpy(t, &n, sizeof(float));
	    t += sizeof(float);
	}
	return(len);
#endif
      case MPI_DOUBLE:
        len = (avl+1) * sizeof(double);
	t = *buf = (void*) malloc(len);

	for(i=0;i<=avl;i++) {
	    double n;
	    sv_tmp = av_fetch(array, i, 0);
	    n = SvNV(*sv_tmp);
	    memcpy(t, &n, sizeof(double));
	    t += sizeof(double);
	}
	return(len);
      default:
	croak("Unrecognized or unsupported datatype %d in MPIpm_packscalar()",
	      datatype);
	break;
    } 
    return(-1);
}

void MPIpm_unpackarray(void* buf, AV** array, MPI_Datatype datatype, int count) 
{
    int i;
    char* t = buf;

    av_clear(*array);
    switch(datatype) {
      case MPI_STRING:
	croak("Unrecognized or unsupported datatype %d in MPIpm_packscalar()",
	      datatype);
        break;
      case MPI_INT:
      case MPI_INTEGER:
        av_extend(*array, count);
        for(i=0;i<count;i++) {
            int u;
	    memcpy(&u, t, sizeof(int));
#ifdef SEND_DEBUG
	    printf("[%d] u=%d\n", getpid(), u);
#endif
            av_push(*array, newSViv(u));
	    t += sizeof(int);
	}
	break;
#ifndef FLOAT_HACK
      case MPI_FLOAT:
	break;
#endif
      case MPI_DOUBLE:
        av_extend(*array, count);
        for(i=0;i<count;i++) {
            double u;
	    memcpy(&u, t, sizeof(double));
#ifdef SEND_DEBUG
	    printf("[%d] u=%g\n", getpid(), u);
#endif
            av_push(*array, newSVnv(u));
	    t += sizeof(double);
	}
	break;
      default:
	croak("Unrecognized or unsupported datatype %d in MPIpm_packscalar()",
	      datatype);
	break;
    } 
}

void MPIpm_packscalar(char* buf, SV* scalar, MPI_Datatype datatype) {
  switch (datatype) {

  case MPI_INT:
  case MPI_INTEGER:
    *(int*)buf = SvIV(scalar);
    break;

  case MPI_DOUBLE:
    *(double*)buf = SvNV(scalar);
    break;

#ifndef FLOAT_HACK        
  case MPI_FLOAT:
    *(float*)buf = (float)SvNV(scalar);
    break;
#endif

  case MPI_CHAR:
    memcpy(buf, SvPV(scalar, PL_na), SvCUR(scalar));
    *(char*)(buf + SvCUR(scalar)) = '\0';
    break;

  case MPI_2COMPLEX:
  case MPI_2DOUBLE_COMPLEX:
  case MPI_2DOUBLE_PRECISION:
  case MPI_2INT:
  case MPI_2INTEGER: 
  case MPI_2REAL:
  case MPI_BYTE:
  case MPI_COMPLEX:
  case MPI_DATATYPE_NULL:
  case MPI_DOUBLE_COMPLEX:
  case MPI_DOUBLE_INT:
  case MPI_DOUBLE_PRECISION:
  case MPI_FLOAT_INT:
  case MPI_LONG:
  case MPI_LONG_DOUBLE:
  case MPI_LONG_DOUBLE_INT:
  case MPI_LONG_INT:
  case MPI_LONG_LONG_INT:
  case MPI_REAL:
  case MPI_SHORT:
  case MPI_SHORT_INT:     
  case MPI_UNSIGNED:
  case MPI_UNSIGNED_CHAR:
  case MPI_UNSIGNED_LONG:
  case MPI_UNSIGNED_SHORT:
    croak("Unsupported datatype %d in MPIpm_packscalar()", datatype);
    break;
   
  default:
    croak("Unrecognized datatype %d in MPIpm_packscalar()", datatype);
    break;
  }

}

void MPIpm_unpackscalar(void* buf, SV* scalar, MPI_Datatype datatype) {
  switch (datatype) {

  case MPI_INT:
  case MPI_INTEGER:
    sv_setiv(scalar, *(int*)buf);
    break;

  case MPI_DOUBLE:
    sv_setnv(scalar, *(double*)buf);
    break;

#ifndef FLOAT_HACK        
  case MPI_FLOAT:
    sv_setnv(scalar, (double)*(float*)buf);    
    break;
#endif

  case MPI_CHAR:
    sv_setpv(scalar, buf);
    break;

  case MPI_2COMPLEX:
  case MPI_2DOUBLE_COMPLEX:
  case MPI_2DOUBLE_PRECISION:
  case MPI_2INT:
  case MPI_2INTEGER: 
  case MPI_2REAL:
  case MPI_BYTE:
  case MPI_COMPLEX:
  case MPI_DATATYPE_NULL:
  case MPI_DOUBLE_COMPLEX:
  case MPI_DOUBLE_INT:
  case MPI_DOUBLE_PRECISION:
  case MPI_FLOAT_INT:
  case MPI_LONG:
  case MPI_LONG_DOUBLE:
  case MPI_LONG_DOUBLE_INT:
  case MPI_LONG_INT:
  case MPI_LONG_LONG_INT:
  case MPI_REAL:
  case MPI_SHORT:
  case MPI_SHORT_INT:     
  case MPI_UNSIGNED:
  case MPI_UNSIGNED_CHAR:
  case MPI_UNSIGNED_LONG:
  case MPI_UNSIGNED_SHORT:
    croak("Unsupported datatype %d in MPIpm_unpackscalar()", datatype);
    break;
   
  default:
    croak("Unrecognized datatype %d in MPIpm_unpackscalar()", datatype);
    break;
  }
}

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
    die(buf);
  }
}
