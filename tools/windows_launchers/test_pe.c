#define _GNU_SOURCE
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <setjmp.h>
#include <sys/mman.h>
#include <uchar.h>
#define MS __attribute__((ms_abi))
typedef uint16_t W;typedef uint32_t D;typedef void* H;
static jmp_buf j;static int rc,scenario,mode,created,closed,waited,shown,envset;
static const W *const drivers[]={u"d3d12",u"vulkan",u"opengl3"};
static const W *const logs[]={u"C:\\Temp Path\\MySpringCarar-DirectX12.log",u"C:\\Temp Path\\MySpringCarar-Vulkan.log",u"C:\\Temp Path\\MySpringCarar-OpenGL.log"};
static const W *const methods[]={u"forward_plus",u"forward_plus",u"gl_compatibility"};
static int equal(const W*a,const W*b){while(*a&&*a==*b)a++,b++;return *a==*b;}
static int contains(const W*a,const W*b){for(;*a;a++){const W*x=a,*y=b;while(*y&&*x==*y)x++,y++;if(!*y)return 1;}return 0;}
static D copy(W*d,const W*s){D n=0;while((d[n]=s[n]))n++;return n;}
static void req(int yes,const char*what){if(!yes){fprintf(stderr,"FAIL scenario=%d mode=%d %s\n",scenario,mode,what);exit(1);}}
static D MS module(H h,W*d,D n){return copy(d,u"C:\\Игры летом\\Carar Launcher.exe");}
static D MS attrs(const W*p){req(equal(p,u"C:\\Игры летом\\MySpringCarar.exe")||equal(p,u"C:\\Игры летом\\MySpringCarar.pck"),"adjacent Unicode absolute path");return scenario==1?0xffffffff:0;}
static D MS temp(D n,W*d){if(scenario==5)return 0;return copy(d,u"C:\\Temp Path\\");}
static int MS env(const W*k,const W*v){req(equal(k,u"CARAR_REQUESTED_RENDERER")&&equal(v,drivers[mode]),"renderer environment");envset++;return scenario!=4;}
static W *MS line(void){static W longline[32768];if(scenario==6){for(int i=0;i<32767;i++)longline[i]='x';longline[0]='x';longline[1]=' ';return longline;}return (W*)u"\"C:\\Игры летом\\Carar Launcher.exe\" --foo \"a b\"";}
static int MS create(const W*app,W*cmd,H a,H b,int c,D d,H e,const W*cwd,void*st,void*pr){req(equal(app,u"C:\\Игры летом\\MySpringCarar.exe"),"executable");req(equal(cwd,u"C:\\Игры летом\\"),"working directory");req(contains(cmd,u"\"C:\\Игры летом\\MySpringCarar.exe\" --main-pack \"C:\\Игры летом\\MySpringCarar.pck\""),"quoted paths");req(contains(cmd,u"--rendering-method ")&&contains(cmd,methods[mode])&&contains(cmd,u"--rendering-driver ")&&contains(cmd,drivers[mode]),"renderer CLI");req(contains(cmd,logs[mode])&&contains(cmd,u"--foo \"a b\""),"log and passthrough");req(*(D*)st==104,"STARTUPINFO size");created++;if(scenario==2)return 0;((H*)pr)[0]=(H)1;((H*)pr)[1]=(H)2;return 1;}
static D MS waitp(H h,D ms){req(h==(H)1&&ms==0xffffffff,"wait process");waited++;return 0;}
static int MS exitcode(H h,D*v){*v=scenario==3?77:0;return scenario!=7;}
static int MS closep(H h){req(h==(H)1||h==(H)2,"handle");closed++;return 1;}
static void MS endp(D v){rc=v;longjmp(j,1);}
static int MS msg(H h,const W*p,const W*t,D flags){shown++;return 0;}
static uint32_t u32(void*p){uint32_t x;memcpy(&x,p,4);return x;}
static uint16_t u16(void*p){uint16_t x;memcpy(&x,p,2);return x;}
static uint64_t u64(void*p){uint64_t x;memcpy(&x,p,8);return x;}
static void *resolve(const char*n){
 #define M(a,b) if(!strcmp(n,#a))return (void*)b
 M(GetModuleFileNameW,module);M(GetFileAttributesW,attrs);M(GetTempPathW,temp);M(SetEnvironmentVariableW,env);M(GetCommandLineW,line);M(CreateProcessW,create);M(WaitForSingleObject,waitp);M(GetExitCodeProcess,exitcode);M(CloseHandle,closep);M(ExitProcess,endp);M(MessageBoxW,msg);return 0;
}
static void check(const char*path){FILE*f=fopen(path,"rb");req(f!=0,"file");uint8_t raw[65536];size_t n=fread(raw,1,sizeof raw,f);fclose(f);req(n>512,"PE file length");uint8_t*p=raw+u32(raw+0x3c),*o=p+24,*s=o+u16(p+20);req(u32(p)==0x4550&&u16(p+4)==0x8664&&u16(o)==0x20b,"PE64");D size=u32(o+56);uint8_t*m=mmap(0,size,PROT_READ|PROT_WRITE|PROT_EXEC,MAP_PRIVATE|MAP_ANONYMOUS,-1,0);req(m!=MAP_FAILED,"mmap");for(int k=0;k<u16(p+6);k++,s+=40){D to=u32(s+12),len=u32(s+16),from=u32(s+20);req((uint64_t)to+len<=size&&(uint64_t)from+len<=n,"section bounds");if(len)memcpy(m+to,raw+from,len);}
 uint8_t*r=m+u32(o+112+5*8);D rs=u32(o+112+5*8+4);uint64_t delta=(uintptr_t)m-u64(o+24);for(D b=0;b<rs;){D page=u32(r+b),sz=u32(r+b+4);for(D i=8;i<sz;i+=2){uint16_t e=u16(r+b+i);if(e>>12==10){uint64_t*x=(void*)(m+page+(e&0xfff));*x+=delta;}else req((e>>12)==0,"relocation type");}b+=sz;}
 for(uint8_t*d=m+u32(o+120);u32(d);d+=20){uint64_t*lookup=(void*)(m+u32(d)),*iat=(void*)(m+u32(d+16));for(;*lookup;lookup++,iat++){void*fn=resolve((char*)m+*lookup+2);req(fn!=0,"import resolve");*iat=(uintptr_t)fn;}}
 void(MS*entry)(void)=(void*)(m+u32(o+16));rc=-1;created=closed=waited=shown=envset=0;if(!setjmp(j))entry();req(rc==(scenario==0?0:scenario==3?77:1),"exit result");if(scenario==0||scenario==3||scenario==7){req(created==1&&closed==2&&waited==1&&envset==1,"success API flow");}else{req(shown==1,"failure dialog");req(created==(scenario==2?1:0),"no surprise process");}if(scenario==0)req(shown==0,"no success dialog");munmap(m,size);printf("PASS mode=%d case=%d\n",mode,scenario);}
int main(int argc,char**argv){req(argc==4,"paths");for(mode=0;mode<3;mode++)for(scenario=0;scenario<8;scenario++)check(argv[mode+1]);puts("24/24 actual PE machine-code mock WinAPI cases PASS (not Windows)");}
