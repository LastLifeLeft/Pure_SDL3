@echo off
set DXC=D:\Tools\DXC\bin\x64\dxc.exe
pushd "%~dp0"
"%DXC%" -T vs_6_0 -E main -Fo quad.vert.dxil quad.vert.hlsl
"%DXC%" -T ps_6_0 -E main -Fo quad.frag.dxil quad.frag.hlsl
echo Done.
popd
