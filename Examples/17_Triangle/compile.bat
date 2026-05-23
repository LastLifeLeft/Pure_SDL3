@echo off
REM Compile the triangle shaders to DXIL for D3D12.
REM Requires dxc.exe in PATH or set DXC below to the absolute path.

set DXC=D:\Tools\DXC\bin\x64\dxc.exe

pushd "%~dp0"

echo Compiling vertex shader...
"%DXC%" -T vs_6_0 -E main -Fo triangle.vert.dxil triangle.vert.hlsl
if errorlevel 1 ( echo FAILED & popd & exit /b 1 )

echo Compiling fragment shader...
"%DXC%" -T ps_6_0 -E main -Fo triangle.frag.dxil triangle.frag.hlsl
if errorlevel 1 ( echo FAILED & popd & exit /b 1 )

echo Done. Output:
dir /b *.dxil

popd
