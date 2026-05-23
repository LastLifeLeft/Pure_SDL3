@echo off
set DXC=D:\Tools\DXC\bin\x64\dxc.exe
pushd "%~dp0"
"%DXC%" -T vs_6_0 -E main -Fo shape.vert.dxil shape.vert.hlsl
"%DXC%" -T ps_6_0 -E main -Fo bg.frag.dxil    bg.frag.hlsl
"%DXC%" -T ps_6_0 -E main -Fo fg.frag.dxil    fg.frag.hlsl
echo Done.
popd
