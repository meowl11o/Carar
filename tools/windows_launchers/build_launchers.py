#!/usr/bin/env python3
import pathlib,subprocess as sp,struct,re
root=pathlib.Path(__file__).resolve().parent
out=root/'bin';out.mkdir(exist_ok=True)
obj=root/'obj';obj.mkdir(exist_ok=True)
dlls={'kernel32.dll':'GetModuleFileNameW GetFileAttributesW GetTempPathW SetEnvironmentVariableW GetCommandLineW CreateProcessW WaitForSingleObject GetExitCodeProcess CloseHandle ExitProcess'.split(),'user32.dll':['MessageBoxW']}
asm=['.section .idata,"aw",@progbits','.balign 8','.globl import_start','import_start:',f'.zero {20*(len(dlls)+1)}']
for j,(dll,names) in enumerate(dlls.items()):
 asm+=['.balign 8',f'.globl lookup{j}',f'lookup{j}:',f'.zero {8*(len(names)+1)}','.balign 8',f'.globl iat{j}',f'iat{j}:']
 for name in names:asm += [f'.globl __imp_{name}',f'__imp_{name}:','.quad 0']
 asm+=['.quad 0',f'.globl dll{j}',f'dll{j}:',f'.asciz "{dll}"']
 for name in names:asm+=['.balign 2',f'.globl hint_{name}',f'hint_{name}:','.short 0',f'.asciz "{name}"']
asm+=['.globl import_end','import_end:']
(obj/'imports.s').write_text('\n'.join(asm)+'\n')
(obj/'link.ld').write_text('''ENTRY(entry)\nSECTIONS { . = 0x1000; .text : { *(.text*) } . = 0x2000; .rdata : { *(.rodata*) } . = 0x3000; .idata : { *(.idata) } . = 0x4000; .bss : { *(.bss*) *(COMMON) } /DISCARD/ : { *(.note*) *(.comment*) *(.eh_frame*) } }\n''')
def run(*a):sp.run([str(x) for x in a],check=True)
def align(v,a):return (v+a-1)&~(a-1)
def pack(fmt,*v):return struct.pack('<'+fmt,*v)
run('as','--64','-o',obj/'imports.elf',obj/'imports.s')
for i,mode in enumerate(('DirectX12','Vulkan','OpenGL')):
 run('gcc','-c','-Os','-ffreestanding','-fshort-wchar','-fpie','-fno-stack-protector','-fno-asynchronous-unwind-tables','-mno-red-zone','-maccumulate-outgoing-args',f'-DMODEL={i}','-o',obj/'main.elf',root/'launcher.c')
 linked=obj/'linked.elf';run('ld','-T',obj/'link.ld','-o',linked,obj/'main.elf',obj/'imports.elf')
 syms={x[2]:int(x[0],16) for line in sp.check_output(['nm',str(linked)],text=True).splitlines() if len((x:=line.split()))==3}
 sections=[]
 for name,rva,flags in [('.text',0x1000,0x60000020),('.rdata',0x2000,0x40000040),('.idata',0x3000,0xc0000040)]:
  f=obj/(name[1:]+'.bin');run('objcopy','--dump-section',name+'='+str(f),linked);data=bytearray(f.read_bytes());assert len(data)<4096;sections.append((name,rva,data,len(data),flags))
 p=sections[2][2];start=syms['import_start'];end=syms['import_end']
 def put(rva,fmt,*v):struct.pack_into('<'+fmt,p,rva-0x3000,*v)
 for j,(dll,names) in enumerate(dlls.items()):
  lookup=syms[f'lookup{j}'];iat=syms[f'iat{j}'];put(start+j*20,'IIIII',lookup,0,0,syms[f'dll{j}'],iat)
  for k,name in enumerate(names):
   assert syms[f'__imp_{name}']==iat+k*8
   value=syms[f'hint_{name}'];put(lookup+k*8,'Q',value);put(iat+k*8,'Q',value)
 # Fully PIC code; one genuine DIR64 relocation in a dedicated data section
 # makes loader support for ASLR explicit, without changing code addresses.
 sections += [('.bss',0x4000,bytearray(),0x50000,0xc0000080),('.data',0x54000,bytearray(pack('Q',0x140001000)),8,0xc0000040),('.reloc',0x55000,bytearray(pack('IIHH',0x54000,12,0xa000,0)),12,0x42000040)]
 hdr_size=align(0x80+4+20+240+40*len(sections),512);image=bytearray(hdr_size);image[:2]=b'MZ';struct.pack_into('<I',image,0x3c,0x80);image[0x80:0x84]=b'PE\0\0'
 struct.pack_into('<HHIIIHH',image,0x84,0x8664,len(sections),0,0,0,240,0x22)
 o=0x98;opt=bytearray(240)
 struct.pack_into('<HBBIIIIIQIIHHHHHHIIIIHHQQQQII',opt,0,0x20b,2,44,align(len(sections[0][2]),512),sum(align(len(x[2]),512) for x in sections[1:]),0x50000,syms['entry'],0x1000,0x140000000,4096,512,6,0,0,0,6,0,0,0x56000,hdr_size,0,2,0x8160,0x100000,0x1000,0x100000,0x1000,0,16)
 struct.pack_into('<II',opt,112+8,start,end-start);struct.pack_into('<II',opt,112+5*8,0x55000,12)
 struct.pack_into('<II',opt,112+12*8,syms['iat0'],syms['iat1']+8*(len(dlls['user32.dll'])+1)-syms['iat0'])
 image[o:o+240]=opt
 for j,(name,rva,data,vs,flags) in enumerate(sections):
  raw=len(image) if data else 0;size=align(len(data),512);h=o+240+j*40
  image[h:h+40]=pack('8sIIIIIIHHI',name.encode(),vs,rva,size,raw,0,0,0,0,flags)
  if data:image.extend(data);image.extend(bytes(size-len(data)))
 exe=out/f'MySpringCarar-{mode}.exe';exe.write_bytes(image);print(exe.name,len(image))
