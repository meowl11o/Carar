package main

import (
 "encoding/json"
 "fmt"
 "io"
 "os"
 "os/exec"
 "path/filepath"
 "strings"
 "sync"
 "time"
)

type renderer struct { Driver, Method, Name, Note, Tag string }
var renderers = []renderer{
 {"d3d12","forward_plus","DirectX 12","Современный API · основной вариант","РЕКОМЕНДУЕМ"},
 {"vulkan","forward_plus","Vulkan","Современный API · альтернатива DX12","АЛЬТЕРНАТИВА"},
 {"opengl3","gl_compatibility","OpenGL","Совместимый режим · старые видеокарты","СОВМЕСТИМОСТЬ"},
}
func rendererArgs(r renderer, log string) []string { return []string{"--rendering-method",r.Method,"--rendering-driver",r.Driver,"--log-file",log} }
func configDir() (string,error) { base,err:=os.UserConfigDir(); if err!=nil{return "",err}; if a:=os.Getenv("LOCALAPPDATA");a!="" {base=a}; return filepath.Join(base,"MSC Lawnchair"),nil }
func logsDir() string { return filepath.Join(os.TempDir(),"MSC Lawnchair") }
func loadChoice(dir string) int {b,err:=os.ReadFile(filepath.Join(dir,"preferences.json"));if err!=nil{return 0};var v struct{Driver string}; if json.Unmarshal(b,&v)!=nil{return 0}; for i,r:=range renderers {if r.Driver==v.Driver{return i}};return 0 }
func saveChoice(dir string,i int) error {if i<0||i>=len(renderers){return fmt.Errorf("invalid renderer")};if err:=os.MkdirAll(dir,0700);err!=nil{return err};b,_:=json.MarshalIndent(struct{Driver string}{renderers[i].Driver},"","  ");p:=filepath.Join(dir,"preferences.json"); f,err:=os.CreateTemp(dir,"pref-");if err!=nil{return err};name:=f.Name();defer os.Remove(name);if _,err=f.Write(b);err!=nil{f.Close();return err};if err=f.Close();err!=nil{return err};return os.Rename(name,p) }
func installed(base string) (string,string,error) {game:=filepath.Join(base,"game");exe:=filepath.Join(game,"MySpringCarar.exe"); for _,p:=range []string{exe,filepath.Join(game,"MySpringCarar.pck")} {s,err:=os.Stat(p);if err!=nil||!s.Mode().IsRegular(){return "","",fmt.Errorf("не найден %s в папке game",filepath.Base(p))}};return game,exe,nil }
// Only recognize affirmative Godot initialization banners, never generic references
// to a driver in errors, fallback explanations or the requested command line.
func actualDriver(data string) string {actual:="";for _,line:=range strings.Split(data,"\n"){s:=strings.ToLower(strings.TrimSpace(line));switch {case strings.HasPrefix(s,"vulkan api "), strings.HasPrefix(s,"vulkan ")&&strings.Contains(s," - using device"):actual="Vulkan";case strings.HasPrefix(s,"direct3d 12 api "),strings.HasPrefix(s,"directx 12 api "),strings.HasPrefix(s,"d3d12 api "),(strings.HasPrefix(s,"d3d12 ")||strings.HasPrefix(s,"direct3d 12 ")||strings.HasPrefix(s,"directx 12 "))&&strings.Contains(s," - using device"):actual="DirectX 12";case strings.HasPrefix(s,"opengl api "),strings.HasPrefix(s,"opengl ")&&strings.Contains(s," - using device"):actual="OpenGL"}};return actual }

func readActual(path string)string {f,e:=os.Open(path);if e!=nil{return ""};defer f.Close();b,_:=io.ReadAll(io.LimitReader(f,256*1024));return actualDriver(string(b))}

type state struct { Choice int; Phase, Detail, EngineLog, LauncherLog, Actual string; Busy bool }
type controller struct { mu sync.Mutex; s state; base,dir string; changed func() }
func newController(base,dir string) *controller {return &controller{base:base,dir:dir,s:state{Choice:loadChoice(dir),Phase:"ГОТОВО",Detail:"Выбери графический API и нажми «Играть»."}}}
func(c *controller) snapshot()state{c.mu.Lock();defer c.mu.Unlock();return c.s}
func(c *controller) update(f func(*state)){c.mu.Lock();f(&c.s);c.mu.Unlock();if c.changed!=nil{c.changed()}}
func(c *controller) selectAPI(i int){c.update(func(s *state){if s.Busy||i<0||i>=len(renderers){return};s.Choice=i;s.Actual="";s.Phase="ГОТОВО";s.Detail="Запрошен "+renderers[i].Name+"; драйвер ещё не подтверждён.";if e:=saveChoice(c.dir,i);e!=nil{s.Detail+=" Не удалось сохранить выбор."}})}
func(c *controller) play(){c.mu.Lock();if c.s.Busy{c.mu.Unlock();return};r:=renderers[c.s.Choice];c.s.Busy=true;c.s.Actual="";c.s.Phase="ЗАПУСК";c.s.Detail="Запрошен "+r.Name+"; ожидаем подтверждение движка.";c.s.EngineLog="";c.s.LauncherLog="";c.mu.Unlock();if c.changed!=nil{c.changed()};go c.run(r)}
func(c *controller) fail(msg string){c.update(func(s *state){s.Busy=false;s.Phase="ОШИБКА";s.Detail=msg})}
func(c *controller) run(r renderer){
 game,exe,e:=installed(c.base);if e!=nil{c.fail(e.Error());return}
 folder:=logsDir();if e=os.MkdirAll(folder,0700);e!=nil{c.fail("Не удалось создать папку журналов: "+e.Error());return}
 stamp:=time.Now().Format("20060102-150405.000000000")+"-"+r.Driver
 engine:=filepath.Join(folder,stamp+"-godot.log");log:=filepath.Join(folder,stamp+"-launcher.log")
 f,e:=os.OpenFile(log,os.O_CREATE|os.O_WRONLY|os.O_EXCL,0600);if e!=nil{c.fail("Не удалось создать журнал запуска: "+e.Error());return};defer f.Close()
 c.update(func(s *state){s.EngineLog=engine;s.LauncherLog=log})
 args:=rendererArgs(r,engine);fmt.Fprintf(f,"MSC Lawnchair\nRequested: %s\nWorking directory: %s\nExecutable: %s\nArguments: %q\n--- child stdout/stderr ---\n",r.Driver,game,exe,args)
 cmd:=exec.Command(exe,args...);cmd.Dir=game;cmd.Stdout=f;cmd.Stderr=f
 if e=cmd.Start();e!=nil{fmt.Fprintf(f,"\nStart failed: %v\n",e);c.fail("Не удалось запустить игру: "+e.Error());return}
 c.update(func(s *state){s.Phase="ИГРА ЗАПУЩЕНА";s.Detail="Запрошен "+r.Name+"; драйвер ещё не подтверждён."})
 done:=make(chan error,1);go func(){done<-cmd.Wait()}();ticker:=time.NewTicker(400*time.Millisecond);defer ticker.Stop()
 refresh:=func(){a:=readActual(engine);if a==""{a=readActual(log)};if a!=""{c.update(func(s *state){s.Actual=a;if a!=r.Name{s.Detail="Движок выбрал "+a+" вместо "+r.Name+"."}else{s.Detail="Подтверждён драйвер "+a+"."}})}}
 for{select{case <-ticker.C:refresh();case err:=<-done:refresh(); code:=cmd.ProcessState.ExitCode();fmt.Fprintf(f,"\n--- child exit ---\nExit: %d (0x%08X)\nWait: %v\n",code,uint32(code),err);c.update(func(s *state){s.Busy=false;if err!=nil{s.Phase="ОШИБКА";s.Detail=fmt.Sprintf("Игра завершилась с кодом 0x%08X. Выбери другой API или повтори.",uint32(code))}else{s.Phase="ИГРА ЗАКРЫТА";s.Detail="Можно запустить игру снова."};if s.Actual==""{s.Detail+=" Драйвер не подтверждён."} });return}}
}
