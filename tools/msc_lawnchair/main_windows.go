//go:build windows
package main

import (
 "os"
 "path/filepath"
 "runtime"
 "syscall"
 "unsafe"
)

var user=syscall.NewLazyDLL("user32.dll")
var gdi=syscall.NewLazyDLL("gdi32.dll")
var kernel=syscall.NewLazyDLL("kernel32.dll")
var shell=syscall.NewLazyDLL("shell32.dll")
func up(name string)*syscall.LazyProc{return user.NewProc(name)}
func gp(name string)*syscall.LazyProc{return gdi.NewProc(name)}
//go:uintptrescapes
func call(p *syscall.LazyProc,a ...uintptr)uintptr {r,_,_:=p.Call(a...);return r}
var utf16Cache=map[string]*uint16{}
func ptr(s string)uintptr {p:=utf16Cache[s];if p==nil{p,_=syscall.UTF16PtrFromString(s);utf16Cache[s]=p};return uintptr(unsafe.Pointer(p))}
func color(r,g,b uint32)uintptr{return uintptr(r|(g<<8)|(b<<16))}
type rect struct{L,T,R,B int32}
type point struct{X,Y int32}
type paintStruct struct{DC uintptr;Erase int32;Paint rect;Restore,Update int32;Reserved [32]byte}
type wndClass struct{Size,Style uint32;Proc uintptr;ClsExtra,WndExtra int32;Instance,Icon,Cursor,Brush,Menu,Class,IconSmall uintptr}
type message struct{HWnd uintptr;Msg uint32;W,L uintptr;Time uint32;Pt point;Private uint32}
var hwnd uintptr
var app *controller
var keyboardFocus int=3
var hover int=-1
const logicalW=780
const logicalH=600
const wmApp=0x8001
var palette=struct{ bg,panel,card,line,primary,muted,white,accent,green,amber uintptr }{
 color(18,25,24),color(25,34,32),color(31,43,39),color(56,74,63),color(175,213,147),color(144,164,151),color(233,239,231),color(74,114,82),color(118,198,135),color(233,170,104),
}
var defWindow=up("DefWindowProcW")
var invalidate=up("InvalidateRect")
func redraw(){if hwnd!=0{call(invalidate,hwnd,0,0)}}
func scale(v int32,d int32)int32{return (v*d+logicalW/2)/logicalW}
func rr(x,y,w,h int32,d int32)rect{return rect{scale(x,d),scale(y,d),scale(x+w,d),scale(y+h,d)}}
func br(c uintptr)uintptr{return call(gp("CreateSolidBrush"),c)}
func fill(dc uintptr,r rect,c uintptr){b:=br(c);call(up("FillRect"),dc,uintptr(unsafe.Pointer(&r)),b);call(gp("DeleteObject"),b)}
func outline(dc uintptr,r rect,c uintptr){b:=br(c);call(up("FrameRect"),dc,uintptr(unsafe.Pointer(&r)),b);call(gp("DeleteObject"),b)}
func text(dc uintptr,r rect,s string,sz,weight int32,c uintptr,flags uintptr,d int32){
 font:=call(gp("CreateFontW"),uintptr(int64(-scale(sz,d))),0,0,0,uintptr(weight),0,0,0,1,0,0,5,0,ptr("Segoe UI"));old:=call(gp("SelectObject"),dc,font);call(gp("SetBkMode"),dc,1);call(gp("SetTextColor"),dc,c);v,_:=syscall.UTF16FromString(s);call(up("DrawTextW"),dc,uintptr(unsafe.Pointer(&v[0])),uintptr(len(v)-1),uintptr(unsafe.Pointer(&r)),flags);runtime.KeepAlive(v);call(gp("SelectObject"),dc,old);call(gp("DeleteObject"),font)
}
func ellipse(dc uintptr,r rect,c uintptr){b:=br(c);old:=call(gp("SelectObject"),dc,b);pen:=call(gp("GetStockObject"),8);op:=call(gp("SelectObject"),dc,pen);call(gp("Ellipse"),dc,uintptr(r.L),uintptr(r.T),uintptr(r.R),uintptr(r.B));call(gp("SelectObject"),dc,op);call(gp("SelectObject"),dc,old);call(gp("DeleteObject"),b)}
const single=0x20|0x4|0x8000 // singleline / vcenter / end ellipsis
const multiline=0x10|0x800 // wordbreak / noprefix
func paint(h uintptr){
 var ps paintStruct;dc:=call(up("BeginPaint"),h,uintptr(unsafe.Pointer(&ps)));defer call(up("EndPaint"),h,uintptr(unsafe.Pointer(&ps)))
 var cr rect;call(up("GetClientRect"),h,uintptr(unsafe.Pointer(&cr)));if cr.R<=0||cr.B<=0{return};d:=cr.R
 m:=call(gp("CreateCompatibleDC"),dc);bmp:=call(gp("CreateCompatibleBitmap"),dc,uintptr(cr.R),uintptr(cr.B));old:=call(gp("SelectObject"),m,bmp);defer func(){call(gp("SelectObject"),m,old);call(gp("DeleteObject"),bmp);call(gp("DeleteDC"),m)}()
 r:=func(x,y,w,z int32)rect{return rr(x,y,w,z,d)};f:=func(x,y,w,z int32,c uintptr){fill(m,r(x,y,w,z),c)};t:=func(x,y,w,z int32,s string,sz,weight int32,c uintptr,flags uintptr){text(m,r(x,y,w,z),s,sz,weight,c,flags,d)}
 fill(m,cr,palette.bg);f(0,0,780,6,palette.primary);f(36,26,38,38,palette.accent);t(39,26,32,38,"M",24,800,palette.white,single|1)
 t(86,24,600,18,"G LABS  /  БЕРЕГОВОЕ 1998",12,700,palette.primary,single);t(86,43,650,24,"MY SPRING CARAR  ·  ЗАПУСК ИГРЫ",13,400,palette.muted,single)
 t(36,77,708,58,"MSC Lawnchair",40,750,palette.white,single);t(38,137,700,25,"Выбор графического API",17,600,palette.muted,single)
 s:=app.snapshot()
 for i,k:=range renderers{y:=int32(177+i*70);box:=r(36,y,708,60);sel:=i==s.Choice;bg:=palette.card;if hover==i&&!s.Busy{bg=color(40,54,46)};if sel{bg=color(40,59,45)};fill(m,box,bg);line:=palette.line;if sel||keyboardFocus==i{line=palette.primary};outline(m,box,line);if sel{f(36,y,4,60,palette.primary)}
  ellipse(m,r(51,y+19,22,22),palette.muted);ellipse(m,r(53,y+21,18,18),bg);if sel{ellipse(m,r(56,y+24,12,12),palette.primary)}
  t(90,y+4,380,28,k.Name,21,700,palette.white,single);t(90,y+31,450,24,k.Note,13,400,palette.muted,single)
  t(540,y+11,186,38,k.Tag,11,700,func()uintptr{if sel{return palette.primary};return palette.muted}(),single|2)
 }
 f(36,397,708,90,palette.panel);outline(m,r(36,397,708,90),palette.line);statusColor:=palette.primary;if s.Phase=="ОШИБКА"{statusColor=palette.amber};if s.Busy{statusColor=palette.green}
 ellipse(m,r(52,413,10,10),statusColor);t(72,403,420,28,s.Phase,13,700,statusColor,single)
 actual:="ДРАЙВЕР: НЕ ПОДТВЕРЖДЁН";if s.Actual!=""{actual="ДРАЙВЕР: "+s.Actual};t(460,403,268,28,actual,12,700,palette.muted,single|2)
 t(52,436,675,43,s.Detail,14,400,palette.white,multiline)
 // Primary/secondary action buttons. Keyboard focus is distinct from hover.
 labels:=[]string{"ИГРАТЬ  →","ОТКРЫТЬ ЛОГ","ВЫХОД"};if s.Busy{labels[0]="ИГРА РАБОТАЕТ"}else if s.Phase=="ОШИБКА"{labels[0]="ПОВТОРИТЬ  →"}
 btns:=[][4]int32{{36,507,332,56},{380,507,224,56},{616,507,128,56}}
 for i,b:=range btns{idx:=i+3;bg:=palette.card;fg:=palette.white;if i==0{bg=palette.primary;fg=palette.bg;if s.Busy{bg=palette.accent;fg=palette.white}};if hover==idx&&!s.Busy{if i==0{bg=color(199,226,175)}else{bg=color(45,64,52)}};f(b[0],b[1],b[2],b[3],bg);line:=palette.line;if keyboardFocus==idx{line=palette.white};outline(m,r(b[0],b[1],b[2],b[3]),line);t(b[0]+5,b[1]+4,b[2]-10,b[3]-8,labels[i],16,700,fg,single|1)}
 t(36,571,550,22,"1 / 2 / 3 — API     Enter — играть     Tab — фокус",12,400,palette.muted,single);t(602,571,142,22,"LAWNCHAIR 1.0",12,700,palette.muted,single|2)
 call(gp("BitBlt"),dc,0,0,uintptr(cr.R),uintptr(cr.B),m,0,0,0xCC0020)
}
func hit(h uintptr,x,y int32)int{var c rect;call(up("GetClientRect"),h,uintptr(unsafe.Pointer(&c)));if c.R<=0{return -1};x=x*logicalW/c.R;y=y*logicalW/c.R;for i:=0;i<3;i++{top:=int32(177+i*70);if x>=36&&x<=744&&y>=top&&y<=top+60{return i}};if y>=507&&y<=563{if x>=36&&x<=368{return 3};if x>=380&&x<=604{return 4};if x>=616&&x<=744{return 5}};return -1}
func openLog(){s:=app.snapshot();p:=s.EngineLog;if s.Phase=="ОШИБКА"{p=s.LauncherLog};if _,e:=os.Stat(p);p==""||e!=nil{p=s.LauncherLog};if p==""{p=logsDir();if e:=os.MkdirAll(p,0700);e!=nil{errBox("Не удалось открыть журнал.");return}};if call(shell.NewProc("ShellExecuteW"),hwnd,ptr("open"),ptr(p),0,0,1)<=32{errBox("Не удалось открыть журнал.")}}
func errBox(s string){call(up("MessageBoxW"),hwnd,ptr(s),ptr("MSC Lawnchair"),0x10)}
func activate(i int){switch i{case 0,1,2:app.selectAPI(i);case 3:app.play();case 4:openLog();case 5:call(up("PostMessageW"),hwnd,0x10,0,0)}}
func windowProc(h uintptr,msg uint32,w,l uintptr)uintptr{switch msg{case 0xF:paint(h);return 0;case 0x14:return 1;case wmApp:redraw();return 0;case 0x200:n:=hit(h,int32(int16(l)),int32(int16(l>>16)));if n!=hover{hover=n;redraw()};return 0;case 0x201:n:=hit(h,int32(int16(l)),int32(int16(l>>16)));if n>=0{keyboardFocus=n;activate(n);redraw()};return 0;case 0x100:
 switch w {case 0x09:if call(up("GetKeyState"),0x10)&0x8000!=0{keyboardFocus=(keyboardFocus+5)%6}else{keyboardFocus=(keyboardFocus+1)%6};redraw();case 0x0D:if keyboardFocus<=3{activate(3)}else{activate(keyboardFocus)};case 0x20:activate(keyboardFocus);case 0x31,0x32,0x33:keyboardFocus=int(w-0x31);activate(keyboardFocus);case 0x26,0x25:i:=(app.snapshot().Choice+2)%3;keyboardFocus=i;activate(i);case 0x28,0x27:i:=(app.snapshot().Choice+1)%3;keyboardFocus=i;activate(i);case 0x1B:activate(5)};return 0
 case 0x2E0:if l!=0{r:=(*rect)(unsafe.Pointer(l));call(up("SetWindowPos"),h,0,uintptr(r.L),uintptr(r.T),uintptr(r.R-r.L),uintptr(r.B-r.T),0x14);redraw()};return 0
 case 0x2:call(up("PostQuitMessage"),0);return 0};return call(defWindow,h,uintptr(msg),w,l)}
func main(){runtime.LockOSThread();if p:=up("SetProcessDpiAwarenessContext");p.Find()==nil{call(p,^uintptr(3))}else{call(up("SetProcessDPIAware"))};base,e:=os.Executable();if e!=nil{errBox(e.Error());return};dir,e:=configDir();if e!=nil{errBox(e.Error());return};app=newController(filepath.Dir(base),dir)
 inst:=call(kernel.NewProc("GetModuleHandleW"),0);cls:=ptr("MSCLawnchairWindow");cursor:=call(up("LoadCursorW"),0,32512);icon:=call(up("LoadIconW"),0,32512)
 wc:=wndClass{Size:uint32(unsafe.Sizeof(wndClass{})),Style:3,Proc:syscall.NewCallback(windowProc),Instance:inst,Icon:icon,IconSmall:icon,Cursor:cursor,Class:cls};if call(up("RegisterClassExW"),uintptr(unsafe.Pointer(&wc)))==0{errBox("Не удалось зарегистрировать окно.");return}
 dpi:=uintptr(96);if p:=up("GetDpiForSystem");p.Find()==nil{if n:=call(p);n!=0{dpi=n}}
 style:=uintptr(0x00CA0000);r:=rect{0,0,int32(logicalW*dpi/96),int32(logicalH*dpi/96)};if p:=up("AdjustWindowRectExForDpi");p.Find()==nil{call(p,uintptr(unsafe.Pointer(&r)),style,0,0,dpi)}else{call(up("AdjustWindowRectEx"),uintptr(unsafe.Pointer(&r)),style,0,0)}
 w,h:=r.R-r.L,r.B-r.T;sw:=int32(call(up("GetSystemMetrics"),0));sh:=int32(call(up("GetSystemMetrics"),1));x,y:=(sw-w)/2,(sh-h)/2;if x<0{x=0};if y<0{y=0}
 hwnd=call(up("CreateWindowExW"),0,cls,ptr("MSC Lawnchair — My Spring Carar"),style,uintptr(x),uintptr(y),uintptr(w),uintptr(h),0,0,inst,0);if hwnd==0{errBox("Не удалось открыть окно.");return};app.changed=func(){call(up("PostMessageW"),hwnd,wmApp,0,0)};call(up("ShowWindow"),hwnd,5);call(up("UpdateWindow"),hwnd)
 var msg message;for {result:=int32(call(up("GetMessageW"),uintptr(unsafe.Pointer(&msg)),0,0,0));if result<=0{break};call(up("TranslateMessage"),uintptr(unsafe.Pointer(&msg)));call(up("DispatchMessageW"),uintptr(unsafe.Pointer(&msg)))}
}
