/* Native freestanding Win64 launcher. All OS calls use the Microsoft x64 ABI. */
#include <stdint.h>
#include <stddef.h>
#define WINAPI __attribute__((ms_abi))
typedef uint16_t W;
typedef uint32_t D;
typedef void * HANDLE;
struct STARTUP { D cb; W *reserved,*desktop,*title; D x,y,xsize,ysize,xchars,ychars,fill,flags; uint16_t show,cbreserved; unsigned char *p; HANDLE in,out,err; };
struct PROC { HANDLE process,thread; D pid,tid; };
#define API(name, ret, ...) extern ret (WINAPI * volatile __imp_##name)(__VA_ARGS__)
API(GetModuleFileNameW,D,HANDLE,W*,D);
API(GetFileAttributesW,D,const W*);
API(GetTempPathW,D,D,W*);
API(SetEnvironmentVariableW,int,const W*,const W*);
API(GetCommandLineW,W*,void);
API(CreateProcessW,int,const W*,W*,void*,void*,int,D,void*,const W*,struct STARTUP*,struct PROC*);
API(WaitForSingleObject,D,HANDLE,D);
API(GetExitCodeProcess,int,HANDLE,D*);
API(CloseHandle,int,HANDLE);
API(ExitProcess,void,D);
API(MessageBoxW,int,HANDLE,const W*,const W*,D);
#define F(n) __imp_##n
#ifndef MODEL
#define MODEL 0
#endif
#if MODEL==0
#define DRIVER L"d3d12"
#define METHOD L"forward_plus"
#define TITLE L"DirectX12"
#elif MODEL==1
#define DRIVER L"vulkan"
#define METHOD L"forward_plus"
#define TITLE L"Vulkan"
#else
#define DRIVER L"opengl3"
#define METHOD L"gl_compatibility"
#define TITLE L"OpenGL"
#endif
static W path[32768], exe[32768], pck[32768], logpath[32768], cmd[32768];
static unsigned count(const W*s){unsigned n=0;while(s[n])n++;return n;}
static int cat(W*d,const W*s){unsigned n=count(d),m=count(s);if(n+m>=32768)return 0;for(unsigned i=0;i<=m;i++)d[n+i]=s[i];return 1;}
static int quote(W*d,const W*s){return cat(d,L"\"")&&cat(d,s)&&cat(d,L"\"");}
static int fail(const W*s){F(MessageBoxW)(0,s,L"My Spring Carar — " TITLE,0x10);return 1;}
static int file(const W*s){D a=F(GetFileAttributesW)(s);return a!=0xffffffffu&&!(a&0x10);}
static const W *tail(const W*p){while(*p==32||*p==9)p++;int quoted=0;while(*p){if(*p==34)quoted=!quoted;else if(!quoted&&(*p==32||*p==9))break;p++;}while(*p==32||*p==9)p++;return p;}
static int run(void){D n=F(GetModuleFileNameW)(0,path,32768);if(!n||n>=32768)return fail(L"Cannot determine launcher directory.");while(n&&path[n-1]!=92&&path[n-1]!=47)n--;if(!n)return fail(L"Invalid launcher path.");path[n]=0;
 if(!cat(exe,path)||!cat(exe,L"MySpringCarar.exe")||!cat(pck,path)||!cat(pck,L"MySpringCarar.pck"))return fail(L"Path too long.");
 if(!file(exe)||!file(pck))return fail(L"Missing adjacent MySpringCarar.exe or MySpringCarar.pck. Extract all archive files together.");
 n=F(GetTempPathW)(32768,logpath);if(!n||n>=32768||!cat(logpath,L"MySpringCarar-" TITLE L".log"))return fail(L"Cannot determine TEMP log path.");
 if(!F(SetEnvironmentVariableW)(L"CARAR_REQUESTED_RENDERER",DRIVER))return fail(L"Cannot set requested renderer environment.");
 if(!quote(cmd,exe)||!cat(cmd,L" --main-pack ")||!quote(cmd,pck)||!cat(cmd,L" --rendering-method " METHOD L" --rendering-driver " DRIVER L" --log-file ")||!quote(cmd,logpath)||!cat(cmd,L" ")||!cat(cmd,tail(F(GetCommandLineW)())))return fail(L"Command line too long.");
 struct STARTUP st={0};struct PROC pr={0};st.cb=sizeof(st);
 if(!F(CreateProcessW)(exe,cmd,0,0,0,0,0,path,&st,&pr))return fail(L"Cannot start MySpringCarar.exe. Check the extracted files and GPU driver.");
 F(CloseHandle)(pr.thread);D result=1;if(F(WaitForSingleObject)(pr.process,0xffffffffu)==0){if(!F(GetExitCodeProcess)(pr.process,&result))result=1;}F(CloseHandle)(pr.process);if(result)F(MessageBoxW)(0,logpath,L"My Spring Carar exited with error. Log:",0x10);return (int)result;
}
void WINAPI entry(void){F(ExitProcess)((D)run());}
