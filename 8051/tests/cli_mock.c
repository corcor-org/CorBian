/* SPDX-License-Identifier: LicenseRef-CPUL-1.1 */
#define _GNU_SOURCE
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <unistd.h>
#include <fcntl.h>
#include <errno.h>
#include <sys/syscall.h>
#include <sys/ioctl.h>
#include "corbian_8051.h"
static int fake_fd=777;
static unsigned long env_ul(const char *n, unsigned long d){ const char *v=getenv(n); if(!v) return d; return strtoul(v,0,0); }
static void logcmd(const char *fmt, ...){
    const char *lp=getenv("MOCK_LOG"); if(!lp) return;
    int fd=syscall(SYS_openat,AT_FDCWD,lp,O_WRONLY|O_CREAT|O_APPEND,0644); if(fd<0) return;
    char b[256]; va_list ap; va_start(ap,fmt); int n=vsnprintf(b,sizeof b,fmt,ap); va_end(ap);
    if(n>0) syscall(SYS_write,fd,b,(size_t)n);
    syscall(SYS_close,fd);
}
static unsigned int base_flags(void){
    unsigned int f=0x03ffffffu;
    f &= ~((1u<<3)|(1u<<4)|(1u<<8));
    return f;
}
int open(const char *path, int flags, ...){
    mode_t mode=0;
    if(flags & O_CREAT){ va_list ap; va_start(ap,flags); mode=va_arg(ap,int); va_end(ap); }
    if(strstr(path,"corbian-8051-fake")) return fake_fd;
    return syscall(SYS_openat,AT_FDCWD,path,flags,mode);
}
int open64(const char *path, int flags, ...){
    mode_t mode=0;
    if(flags & O_CREAT){ va_list ap; va_start(ap,flags); mode=va_arg(ap,int); va_end(ap); }
    if(strstr(path,"corbian-8051-fake")) return fake_fd;
    return syscall(SYS_openat,AT_FDCWD,path,flags|O_LARGEFILE,mode);
}
int openat(int dfd, const char *path, int flags, ...){
    mode_t mode=0;
    if(flags & O_CREAT){ va_list ap; va_start(ap,flags); mode=va_arg(ap,int); va_end(ap); }
    if(strstr(path,"corbian-8051-fake")) return fake_fd;
    return syscall(SYS_openat,dfd,path,flags,mode);
}
int close(int fd){ if(fd==fake_fd) return 0; return syscall(SYS_close,fd); }
int ioctl(int fd, unsigned long req, ...){
    if(fd!=fake_fd) return syscall(SYS_ioctl,fd,req,0);
    va_list ap; va_start(ap,req); void *arg=va_arg(ap,void*); va_end(ap);
    if(req==C8051_IOC_STATUS){
        struct c8051_status *st=arg; memset(st,0,sizeof *st);
        st->abi=(uint32_t)env_ul("MOCK_ABI",C8051_ABI_VERSION); st->state=C8051_STATE_STOPPED;
        st->flags=(uint32_t)env_ul("MOCK_STATUS_FLAGS",base_flags()); logcmd("STATUS\n"); return 0;
    }
    if(req==C8051_IOC_PROBE){
        struct c8051_probe *p=arg; memset(p,0,sizeof *p);
        p->abi=(uint32_t)env_ul("MOCK_ABI",C8051_ABI_VERSION);
        p->flags=(uint32_t)env_ul("MOCK_FLAGS",base_flags());
        p->regs_ok_mask=0x3ff;
        uint32_t vals[10]={0x380,0,0x05200084,0x05200000,0,0,0xb8,0xc000c,0,0};
        for(int i=0;i<10;i++) p->regs[i]=vals[i];
        p->code_base=0x05200000; p->xdata_base=0x05200000; p->status_offset=0x1600;
        p->sram_size=(uint32_t)env_ul("MOCK_SRAM_SIZE",0x2000); p->bridge_baseline=0x380;
        logcmd("PROBE flags=0x%x\n",p->flags); return 0;
    }
    if(req==C8051_IOC_SRAM_STATUS){
        struct c8051_sram_status *sa=arg; memset(sa,0,sizeof *sa);
        sa->abi=C8051_ABI_VERSION; sa->coherent=1; sa->len=C8051_STATUS_LEN; sa->error=0;
        unsigned char *d=sa->data;
        d[0]='C'; d[1]='B'; d[2]='5'; d[3]='1';
        d[4]=2; d[8]=0x78; d[9]=0x56; d[10]=0x34; d[11]=0x12;
        d[12]=0x78; d[13]=0x56; d[14]=0x34; d[15]=0x12;
        d[16]=100; d[20]=2; d[24]=1;
        logcmd("SRAM_STATUS\n"); return 0;
    }
    if(req==C8051_IOC_SRAM_READ){
        struct c8051_sram_read *sr=arg;
        logcmd("SRAM_READ offset=0x%x len=0x%x\n",sr->offset,sr->len);
        if(env_ul("MOCK_SHORT",0)) { sr->len=1; sr->result=0; if(sr->len) sr->data[0]=0x41; return 0; }
        for(uint32_t i=0;i<sr->len && i<C8051_MAX_IMAGE;i++) sr->data[i]=(unsigned char)((sr->offset+i)&0xff);
        sr->result=0; return 0;
    }
    if(req==C8051_IOC_LOAD || req==C8051_IOC_START || req==C8051_IOC_STOP){
        logcmd("WRITE_CMD\n"); return 0;
    }
    return -1;
}
