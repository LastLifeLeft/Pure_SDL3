@echo off
set DXC=D:\Tools\DXC\bin\x64\dxc.exe
pushd "%~dp0"
"%DXC%" -T vs_6_0 -E main -Fo cube.vert.dxil cube.vert.hlsl
"%DXC%" -T ps_6_0 -E main -Fo cube.frag.dxil cube.frag.hlsl
echo Done.
popd
