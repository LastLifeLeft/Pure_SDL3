; ---------------------------------------------------------------------------
;   Smoke test #19 - GPU Phase 3E: depth-tested rotating cube.
;
;   What this demo verifies:
;     * SDL_GPUDepthStencilState wiring (enable_depth_test / write / LESS).
;     * SDL_GPUDepthStencilTargetInfo + a real depth texture each frame.
;     * Picking a supported depth format via GPUTextureSupportsFormat().
;     * Per-frame uniform with a hand-built 4x4 row-major matrix.
;
;   Controls:
;     D        - toggle depth test (rebuilds without it -> visible Z fighting).
;     Esc / X  - quit.
;
;   With depth ON, far faces are hidden behind near faces no matter what order
;   we draw them in. With it OFF, whichever triangle the GPU draws last wins,
;   so the cube looks "inside-out" / chaotic depending on rotation.
; ---------------------------------------------------------------------------

IncludePath #PB_Compiler_FilePath + "../Modules"
IncludeFile "SDL3.pbi"

CompilerIf #PB_Compiler_32Bit
    CompilerError "32 bits isn't supported"
CompilerEndIf


IncludePath #PB_Compiler_FilePath
DataSection
    VertShaderStart:  : IncludeBinary "19_DepthCube/cube.vert.dxil" : VertShaderEnd:
    FragShaderStart:  : IncludeBinary "19_DepthCube/cube.frag.dxil" : FragShaderEnd:
EndDataSection


Structure Vertex                     ; 24 bytes
    x.f : y.f : z.f                  ; position
    r.f : g.f : b.f                  ; color
EndStructure

Structure MVPUniform Align #PB_Structure_AlignC
    ; Row-major 4x4 matrix - matches HLSL `row_major float4x4` declaration.
    m00.f : m01.f : m02.f : m03.f
    m10.f : m11.f : m12.f : m13.f
    m20.f : m21.f : m22.f : m23.f
    m30.f : m31.f : m32.f : m33.f
EndStructure


; ---- Init ----------------------------------------------------------------
If Not SDL3::LoadLibrary(#PB_Compiler_FilePath + "../SDL3.dll")
    MessageRequester("Pure_SDL3", "Failed to load SDL3.dll") : End
EndIf
If Not SDL3::Init(SDL3::#SDL_INIT_VIDEO)
    MessageRequester("Pure_SDL3", "SDL_Init failed: " + SDL3::GetError()) : End
EndIf

Define WinW = 800
Define WinH = 600
Define *Win = SDL3::CreateWindow("Pure_SDL3 GPU Depth Cube  [D] toggle depth", WinW, WinH, SDL3::#SDL_WINDOW_RESIZABLE)
Define *Dev = SDL3::CreateGPUDevice(SDL3::#SDL_GPU_SHADERFORMAT_DXIL, #False, "")
If *Dev = 0
    MessageRequester("Pure_SDL3", "CreateGPUDevice failed: " + SDL3::GetError()) : End
EndIf
If Not SDL3::ClaimWindowForGPUDevice(*Dev, *Win)
    MessageRequester("Pure_SDL3", "ClaimWindowForGPUDevice failed: " + SDL3::GetError()) : End
EndIf
Define SwapFormat.l = SDL3::GetGPUSwapchainTextureFormat(*Dev, *Win)


; ---- Pick a supported depth format --------------------------------------
; Prefer D24_UNORM_S8_UINT (cheap + universally supported on D3D12); fall
; back to D32_FLOAT, then D16_UNORM. Bail out if none of them works.
Define DepthFormat.l = 0
If SDL3::GPUTextureSupportsFormat(*Dev, SDL3::#SDL_GPU_TEXTUREFORMAT_D24_UNORM_S8_UINT, SDL3::#SDL_GPU_TEXTURETYPE_2D, SDL3::#SDL_GPU_TEXTUREUSAGE_DEPTH_STENCIL_TARGET)
    DepthFormat = SDL3::#SDL_GPU_TEXTUREFORMAT_D24_UNORM_S8_UINT
ElseIf SDL3::GPUTextureSupportsFormat(*Dev, SDL3::#SDL_GPU_TEXTUREFORMAT_D32_FLOAT, SDL3::#SDL_GPU_TEXTURETYPE_2D, SDL3::#SDL_GPU_TEXTUREUSAGE_DEPTH_STENCIL_TARGET)
    DepthFormat = SDL3::#SDL_GPU_TEXTUREFORMAT_D32_FLOAT
ElseIf SDL3::GPUTextureSupportsFormat(*Dev, SDL3::#SDL_GPU_TEXTUREFORMAT_D16_UNORM, SDL3::#SDL_GPU_TEXTURETYPE_2D, SDL3::#SDL_GPU_TEXTUREUSAGE_DEPTH_STENCIL_TARGET)
    DepthFormat = SDL3::#SDL_GPU_TEXTUREFORMAT_D16_UNORM
EndIf
If DepthFormat = 0
    MessageRequester("Pure_SDL3", "No supported depth format!") : End
EndIf


; ---- Shaders -------------------------------------------------------------
Define *EntryPoint = AllocateMemory(8) : PokeS(*EntryPoint, "main", -1, #PB_UTF8)

Define VertInfo.SDL3::SDL_GPUShaderCreateInfo
VertInfo\code_size  = ?VertShaderEnd - ?VertShaderStart
VertInfo\code       = ?VertShaderStart
VertInfo\entrypoint = *EntryPoint
VertInfo\format     = SDL3::#SDL_GPU_SHADERFORMAT_DXIL
VertInfo\stage      = SDL3::#SDL_GPU_SHADERSTAGE_VERTEX
VertInfo\num_uniform_buffers = 1
Define *VS = SDL3::CreateGPUShader(*Dev, @VertInfo)

Define FragInfo.SDL3::SDL_GPUShaderCreateInfo
FragInfo\code_size  = ?FragShaderEnd - ?FragShaderStart
FragInfo\code       = ?FragShaderStart
FragInfo\entrypoint = *EntryPoint
FragInfo\format     = SDL3::#SDL_GPU_SHADERFORMAT_DXIL
FragInfo\stage      = SDL3::#SDL_GPU_SHADERSTAGE_FRAGMENT
Define *FS = SDL3::CreateGPUShader(*Dev, @FragInfo)

If *VS = 0 Or *FS = 0
    MessageRequester("Pure_SDL3", "Shader creation failed: " + SDL3::GetError()) : End
EndIf


; ---- Pipelines (one with depth, one without) ----------------------------
; Vertex layout: pos(float3) at offset 0, color(float3) at offset 12.
Define VBufDesc.SDL3::SDL_GPUVertexBufferDescription
VBufDesc\slot       = 0
VBufDesc\pitch      = SizeOf(Vertex)
VBufDesc\input_rate = SDL3::#SDL_GPU_VERTEXINPUTRATE_VERTEX

Dim VAttrs.SDL3::SDL_GPUVertexAttribute(1)
VAttrs(0)\location = 0 : VAttrs(0)\buffer_slot = 0 : VAttrs(0)\format = SDL3::#SDL_GPU_VERTEXELEMENTFORMAT_FLOAT3 : VAttrs(0)\offset = 0
VAttrs(1)\location = 1 : VAttrs(1)\buffer_slot = 0 : VAttrs(1)\format = SDL3::#SDL_GPU_VERTEXELEMENTFORMAT_FLOAT3 : VAttrs(1)\offset = 12

Define ColorTargetDesc.SDL3::SDL_GPUColorTargetDescription
ColorTargetDesc\format = SwapFormat

; Shared pipeline base, then we just flip enable_depth_test/write for the
; second variant. Both use the same shaders, vertex layout, color target.
Define PI.SDL3::SDL_GPUGraphicsPipelineCreateInfo
PI\vertex_shader   = *VS
PI\fragment_shader = *FS
PI\vertex_input_state\vertex_buffer_descriptions = @VBufDesc
PI\vertex_input_state\num_vertex_buffers     = 1
PI\vertex_input_state\vertex_attributes      = @VAttrs(0)
PI\vertex_input_state\num_vertex_attributes  = 2
PI\primitive_type                     = SDL3::#SDL_GPU_PRIMITIVETYPE_TRIANGLELIST
PI\rasterizer_state\fill_mode         = SDL3::#SDL_GPU_FILLMODE_FILL
PI\rasterizer_state\cull_mode         = SDL3::#SDL_GPU_CULLMODE_NONE   ; show both sides so depth is unambiguous
PI\rasterizer_state\enable_depth_clip = #True
PI\multisample_state\sample_count     = SDL3::#SDL_GPU_SAMPLECOUNT_1
PI\depth_stencil_state\compare_op     = SDL3::#SDL_GPU_COMPAREOP_LESS
PI\target_info\color_target_descriptions = @ColorTargetDesc
PI\target_info\num_color_targets         = 1
PI\target_info\depth_stencil_format      = DepthFormat
PI\target_info\has_depth_stencil_target  = #True

PI\depth_stencil_state\enable_depth_test  = #True
PI\depth_stencil_state\enable_depth_write = #True
Define *PipelineDepth = SDL3::CreateGPUGraphicsPipeline(*Dev, @PI)

PI\depth_stencil_state\enable_depth_test  = #False
PI\depth_stencil_state\enable_depth_write = #False
Define *PipelineNoDepth = SDL3::CreateGPUGraphicsPipeline(*Dev, @PI)
If *PipelineDepth = 0 Or *PipelineNoDepth = 0
    MessageRequester("Pure_SDL3", "CreateGPUGraphicsPipeline failed: " + SDL3::GetError()) : End
EndIf


; ---- Cube geometry: 8 corners, color-from-position, 36 indices ----------
Define VertCount  = 8
Define VertSize   = VertCount * SizeOf(Vertex)
Define IndexCount = 36
Define IndexSize  = IndexCount * 2     ; 16-bit indices

Define VBI.SDL3::SDL_GPUBufferCreateInfo
VBI\usage = SDL3::#SDL_GPU_BUFFERUSAGE_VERTEX : VBI\size = VertSize
Define *VBuf = SDL3::CreateGPUBuffer(*Dev, @VBI)

Define IBI.SDL3::SDL_GPUBufferCreateInfo
IBI\usage = SDL3::#SDL_GPU_BUFFERUSAGE_INDEX : IBI\size = IndexSize
Define *IBuf = SDL3::CreateGPUBuffer(*Dev, @IBI)


; ---- Depth attachment ---------------------------------------------------
Define DTCI.SDL3::SDL_GPUTextureCreateInfo
DTCI\type   = SDL3::#SDL_GPU_TEXTURETYPE_2D
DTCI\format = DepthFormat
DTCI\usage  = SDL3::#SDL_GPU_TEXTUREUSAGE_DEPTH_STENCIL_TARGET
DTCI\width  = WinW : DTCI\height = WinH
DTCI\layer_count_or_depth = 1
DTCI\num_levels   = 1
DTCI\sample_count = SDL3::#SDL_GPU_SAMPLECOUNT_1
Define *DepthTex = SDL3::CreateGPUTexture(*Dev, @DTCI)
SDL3::SetGPUTextureName(*Dev, *DepthTex, "depth")
Define DepthTexW = WinW
Define DepthTexH = WinH


; ---- Upload vertices + indices via a transfer buffer --------------------
Define TBI.SDL3::SDL_GPUTransferBufferCreateInfo
TBI\usage = SDL3::#SDL_GPU_TRANSFERBUFFERUSAGE_UPLOAD
TBI\size  = VertSize + IndexSize
Define *TBuf = SDL3::CreateGPUTransferBuffer(*Dev, @TBI)
Define *Stage = SDL3::MapGPUTransferBuffer(*Dev, *TBuf, #False)

; 8 cube corners at (+/-0.5)^3. Color = position + 0.5 (so each corner is a
; unique RGB in [0,1] -> the classic "color cube").
Procedure SetVert(*V.Vertex, x.f, y.f, z.f)
    *V\x = x : *V\y = y : *V\z = z
    *V\r = x + 0.5 : *V\g = y + 0.5 : *V\b = z + 0.5
EndProcedure

Define *V.Vertex = *Stage
SetVert(*V,                  -0.5,  0.5, -0.5) : *V + SizeOf(Vertex)   ; 0 TL front
SetVert(*V,                   0.5,  0.5, -0.5) : *V + SizeOf(Vertex)   ; 1 TR front
SetVert(*V,                   0.5, -0.5, -0.5) : *V + SizeOf(Vertex)   ; 2 BR front
SetVert(*V,                  -0.5, -0.5, -0.5) : *V + SizeOf(Vertex)   ; 3 BL front
SetVert(*V,                  -0.5,  0.5,  0.5) : *V + SizeOf(Vertex)   ; 4 TL back
SetVert(*V,                   0.5,  0.5,  0.5) : *V + SizeOf(Vertex)   ; 5 TR back
SetVert(*V,                   0.5, -0.5,  0.5) : *V + SizeOf(Vertex)   ; 6 BR back
SetVert(*V,                  -0.5, -0.5,  0.5)                          ; 7 BL back

; 6 faces, 2 tris each (consistent CCW winding when viewed from outside,
; but cull is off so it doesn't matter visually):
DataSection
    Indices:
    Data.w  0, 1, 2,  0, 2, 3      ; front (-z)
    Data.w  5, 4, 7,  5, 7, 6      ; back  (+z)
    Data.w  4, 5, 1,  4, 1, 0      ; top   (+y)
    Data.w  3, 2, 6,  3, 6, 7      ; bottom (-y)
    Data.w  4, 0, 3,  4, 3, 7      ; left  (-x)
    Data.w  1, 5, 6,  1, 6, 2      ; right (+x)
EndDataSection
CopyMemory(?Indices, *Stage + VertSize, IndexSize)

SDL3::UnmapGPUTransferBuffer(*Dev, *TBuf)

Define *UpCmd = SDL3::AcquireGPUCommandBuffer(*Dev)
Define *Copy  = SDL3::BeginGPUCopyPass(*UpCmd)

Define VSrc.SDL3::SDL_GPUTransferBufferLocation
VSrc\transfer_buffer = *TBuf : VSrc\offset = 0
Define VDst.SDL3::SDL_GPUBufferRegion
VDst\buffer = *VBuf : VDst\offset = 0 : VDst\size = VertSize
SDL3::UploadToGPUBuffer(*Copy, @VSrc, @VDst, #False)

Define ISrc.SDL3::SDL_GPUTransferBufferLocation
ISrc\transfer_buffer = *TBuf : ISrc\offset = VertSize
Define IDst.SDL3::SDL_GPUBufferRegion
IDst\buffer = *IBuf : IDst\offset = 0 : IDst\size = IndexSize
SDL3::UploadToGPUBuffer(*Copy, @ISrc, @IDst, #False)

SDL3::EndGPUCopyPass(*Copy)
SDL3::SubmitGPUCommandBuffer(*UpCmd)
SDL3::ReleaseGPUTransferBuffer(*Dev, *TBuf)


; ---- Per-frame MVP matrix builder ---------------------------------------
; M = ScaleAndMapZ * RotateX(b) * RotateY(a)
; - RotateY by a: spin around vertical
; - RotateX by b: tilt up/down
; - ScaleAndMapZ: aspect on x, and shift Z from [-1, 1] -> [0, 1] for D3D
Procedure BuildMVP(*M.MVPUniform, AngleY.f, AngleX.f, Aspect.f)
    Protected ca.f = Cos(AngleY) : Protected sa.f = Sin(AngleY)
    Protected cb.f = Cos(AngleX) : Protected sb.f = Sin(AngleX)
    *M\m00 = Aspect * ca                : *M\m01 = 0      : *M\m02 = Aspect * sa             : *M\m03 = 0
    *M\m10 = sa * sb                    : *M\m11 = cb     : *M\m12 = -ca * sb                : *M\m13 = 0
    *M\m20 = -sa * cb * 0.5             : *M\m21 = sb*0.5 : *M\m22 = ca * cb * 0.5           : *M\m23 = 0.5
    *M\m30 = 0                          : *M\m31 = 0      : *M\m32 = 0                       : *M\m33 = 1.0
EndProcedure


; ---- Main loop -----------------------------------------------------------
Define Event.SDL3::SDL_Event
Define Running.b   = #True
Define DepthOn.b   = #True
Define StartTime.q = ElapsedMilliseconds()

While Running
    While SDL3::PollEvent(@Event)
        Select Event\type
            Case SDL3::#SDL_EVENT_QUIT, SDL3::#SDL_EVENT_WINDOW_CLOSE_REQUESTED
                Running = #False
            Case SDL3::#SDL_EVENT_KEY_DOWN
                Select Event\key\scancode
                    Case SDL3::#SDL_SCANCODE_ESCAPE
                        Running = #False
                    Case SDL3::#SDL_SCANCODE_D
                        DepthOn ! 1
                EndSelect
            Case SDL3::#SDL_EVENT_WINDOW_RESIZED, SDL3::#SDL_EVENT_WINDOW_PIXEL_SIZE_CHANGED
                ; rebuild depth texture to match the new swapchain size
                Define NewW.l, NewH.l
                SDL3::GetWindowSizeInPixels(*Win, @NewW, @NewH)
                If NewW > 0 And NewH > 0 And (NewW <> DepthTexW Or NewH <> DepthTexH)
                    SDL3::WaitForGPUIdle(*Dev)
                    SDL3::ReleaseGPUTexture(*Dev, *DepthTex)
                    DTCI\width = NewW : DTCI\height = NewH
                    *DepthTex = SDL3::CreateGPUTexture(*Dev, @DTCI)
                    SDL3::SetGPUTextureName(*Dev, *DepthTex, "depth")
                    DepthTexW = NewW : DepthTexH = NewH
                EndIf
        EndSelect
    Wend

    Define T.f = (ElapsedMilliseconds() - StartTime) / 1000.0
    Define MVP.MVPUniform
    Define CurW.l, CurH.l
    SDL3::GetWindowSizeInPixels(*Win, @CurW, @CurH)
    Define Aspect.f = 1.0
    If CurW > 0 And CurH > 0
        Aspect = CurH / CurW            ; keep cube square: shrink x on wide windows
    EndIf
    BuildMVP(@MVP, T * 0.9, T * 0.6, Aspect)

    Define *Cmd = SDL3::AcquireGPUCommandBuffer(*Dev)
    If *Cmd
        SDL3::PushGPUVertexUniformData(*Cmd, 0, @MVP, SizeOf(MVPUniform))

        Define *SwapTex = 0
        Define SwapW.l, SwapH.l
        If SDL3::WaitAndAcquireGPUSwapchainTexture(*Cmd, *Win, @*SwapTex, @SwapW, @SwapH) And *SwapTex
            Define CT.SDL3::SDL_GPUColorTargetInfo
            CT\texture = *SwapTex
            CT\clear_color\r = 0.05 : CT\clear_color\g = 0.05 : CT\clear_color\b = 0.10 : CT\clear_color\a = 1.0
            CT\load_op  = SDL3::#SDL_GPU_LOADOP_CLEAR
            CT\store_op = SDL3::#SDL_GPU_STOREOP_STORE

            Define DT.SDL3::SDL_GPUDepthStencilTargetInfo
            DT\texture          = *DepthTex
            DT\clear_depth      = 1.0
            DT\load_op          = SDL3::#SDL_GPU_LOADOP_CLEAR
            DT\store_op         = SDL3::#SDL_GPU_STOREOP_DONT_CARE
            DT\stencil_load_op  = SDL3::#SDL_GPU_LOADOP_DONT_CARE
            DT\stencil_store_op = SDL3::#SDL_GPU_STOREOP_DONT_CARE
            DT\clear_stencil    = 0

            Define *Pass = SDL3::BeginGPURenderPass(*Cmd, @CT, 1, @DT)
            If *Pass
                If DepthOn
                    SDL3::BindGPUGraphicsPipeline(*Pass, *PipelineDepth)
                Else
                    SDL3::BindGPUGraphicsPipeline(*Pass, *PipelineNoDepth)
                EndIf

                Define VBind.SDL3::SDL_GPUBufferBinding
                VBind\buffer = *VBuf : VBind\offset = 0
                SDL3::BindGPUVertexBuffers(*Pass, 0, @VBind, 1)

                Define IBind.SDL3::SDL_GPUBufferBinding
                IBind\buffer = *IBuf : IBind\offset = 0
                SDL3::BindGPUIndexBuffer(*Pass, @IBind, SDL3::#SDL_GPU_INDEXELEMENTSIZE_16BIT)

                SDL3::DrawGPUIndexedPrimitives(*Pass, IndexCount, 1, 0, 0, 0)
                SDL3::EndGPURenderPass(*Pass)
            EndIf
        EndIf
        SDL3::SubmitGPUCommandBuffer(*Cmd)
    EndIf
Wend


; ---- Cleanup -------------------------------------------------------------
SDL3::WaitForGPUIdle(*Dev)
SDL3::ReleaseGPUTexture(*Dev, *DepthTex)
SDL3::ReleaseGPUBuffer(*Dev, *IBuf)
SDL3::ReleaseGPUBuffer(*Dev, *VBuf)
SDL3::ReleaseGPUGraphicsPipeline(*Dev, *PipelineNoDepth)
SDL3::ReleaseGPUGraphicsPipeline(*Dev, *PipelineDepth)
SDL3::ReleaseGPUShader(*Dev, *VS)
SDL3::ReleaseGPUShader(*Dev, *FS)
FreeMemory(*EntryPoint)
SDL3::ReleaseWindowFromGPUDevice(*Dev, *Win)
SDL3::DestroyGPUDevice(*Dev)
SDL3::DestroyWindow(*Win)
SDL3::Quit()
SDL3::UnloadLibrary()
