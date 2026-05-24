; ---------------------------------------------------------------------------
;   Smoke test #20 - GPU Phase 3F: stencil masking.
;
;   Idea:
;     1. Clear color + depth-stencil targets (stencil = 0 everywhere).
;     2. Draw a full-screen background pattern (no stencil interaction).
;     3. Draw a rotating 5-point star with COLOR WRITES DISABLED and stencil
;        compare = ALWAYS / pass-op = REPLACE / ref = 1. The star "paints" 1
;        into the stencil buffer wherever it covers.
;     4. Draw a different full-screen foreground pattern with stencil compare
;        = EQUAL / ref = 1. Only fragments inside the star get color writes.
;
;   What this exercises in the wrapper:
;     * SDL_GPUDepthStencilState with stencil enabled and front/back op state.
;     * SDL_GPUColorTargetBlendState\enable_color_write_mask + mask = 0.
;     * SetGPUStencilReference (the new Phase 3E entry point).
;     * Picking a depth+stencil format via GPUTextureSupportsFormat.
;
;   Controls: M toggles the mask off (you see only the bg pattern).
;             Esc / window close to quit.
; ---------------------------------------------------------------------------

IncludePath #PB_Compiler_FilePath + "../Modules"
IncludeFile "SDL3.pbi"

CompilerIf #PB_Compiler_32Bit
    CompilerError "32 bits isn't supported"
CompilerEndIf


IncludePath #PB_Compiler_FilePath
DataSection
    VertShaderStart:  : IncludeBinary "20_StencilMask/shape.vert.dxil" : VertShaderEnd:
    BgShaderStart:    : IncludeBinary "20_StencilMask/bg.frag.dxil"    : BgShaderEnd:
    FgShaderStart:    : IncludeBinary "20_StencilMask/fg.frag.dxil"    : FgShaderEnd:
EndDataSection


Structure Vertex2D                   ; 16 bytes
    x.f : y.f                        ; 2D position
    u.f : v.f                        ; UV
EndStructure

Structure MVPUniform Align #PB_Structure_AlignC
    m00.f : m01.f : m02.f : m03.f
    m10.f : m11.f : m12.f : m13.f
    m20.f : m21.f : m22.f : m23.f
    m30.f : m31.f : m32.f : m33.f
EndStructure

Structure TimeUniform Align #PB_Structure_AlignC
    time.f : pad0.f : pad1.f : pad2.f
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
Define *Win = SDL3::CreateWindow("Pure_SDL3 GPU Stencil Mask  [M] toggle mask", WinW, WinH, SDL3::#SDL_WINDOW_RESIZABLE)
Define *Dev = SDL3::CreateGPUDevice(SDL3::#SDL_GPU_SHADERFORMAT_DXIL, #False, "")
If *Dev = 0
    MessageRequester("Pure_SDL3", "CreateGPUDevice failed: " + SDL3::GetError()) : End
EndIf
If Not SDL3::ClaimWindowForGPUDevice(*Dev, *Win)
    MessageRequester("Pure_SDL3", "ClaimWindowForGPUDevice failed: " + SDL3::GetError()) : End
EndIf
Define SwapFormat.l = SDL3::GetGPUSwapchainTextureFormat(*Dev, *Win)


; ---- Need a format with stencil bits ------------------------------------
Define DepthFormat.l = 0
If SDL3::GPUTextureSupportsFormat(*Dev, SDL3::#SDL_GPU_TEXTUREFORMAT_D24_UNORM_S8_UINT, SDL3::#SDL_GPU_TEXTURETYPE_2D, SDL3::#SDL_GPU_TEXTUREUSAGE_DEPTH_STENCIL_TARGET)
    DepthFormat = SDL3::#SDL_GPU_TEXTUREFORMAT_D24_UNORM_S8_UINT
ElseIf SDL3::GPUTextureSupportsFormat(*Dev, SDL3::#SDL_GPU_TEXTUREFORMAT_D32_FLOAT_S8_UINT, SDL3::#SDL_GPU_TEXTURETYPE_2D, SDL3::#SDL_GPU_TEXTUREUSAGE_DEPTH_STENCIL_TARGET)
    DepthFormat = SDL3::#SDL_GPU_TEXTUREFORMAT_D32_FLOAT_S8_UINT
EndIf
If DepthFormat = 0
    MessageRequester("Pure_SDL3", "No supported depth+stencil format!") : End
EndIf


; ---- Shaders -------------------------------------------------------------
Define *EntryPoint = AllocateMemory(8) : PokeS(*EntryPoint, "main", -1, #PB_UTF8)

Define VertInfo.SDL3::SDL_GPUShaderCreateInfo
VertInfo\code_size           = ?VertShaderEnd - ?VertShaderStart
VertInfo\code                = ?VertShaderStart
VertInfo\entrypoint          = *EntryPoint
VertInfo\format              = SDL3::#SDL_GPU_SHADERFORMAT_DXIL
VertInfo\stage               = SDL3::#SDL_GPU_SHADERSTAGE_VERTEX
VertInfo\num_uniform_buffers = 1
Define *VS = SDL3::CreateGPUShader(*Dev, @VertInfo)

Define BgInfo.SDL3::SDL_GPUShaderCreateInfo
BgInfo\code_size           = ?BgShaderEnd - ?BgShaderStart
BgInfo\code                = ?BgShaderStart
BgInfo\entrypoint          = *EntryPoint
BgInfo\format              = SDL3::#SDL_GPU_SHADERFORMAT_DXIL
BgInfo\stage               = SDL3::#SDL_GPU_SHADERSTAGE_FRAGMENT
BgInfo\num_uniform_buffers = 1
Define *FS_Bg = SDL3::CreateGPUShader(*Dev, @BgInfo)

Define FgInfo.SDL3::SDL_GPUShaderCreateInfo
FgInfo\code_size           = ?FgShaderEnd - ?FgShaderStart
FgInfo\code                = ?FgShaderStart
FgInfo\entrypoint          = *EntryPoint
FgInfo\format              = SDL3::#SDL_GPU_SHADERFORMAT_DXIL
FgInfo\stage               = SDL3::#SDL_GPU_SHADERSTAGE_FRAGMENT
FgInfo\num_uniform_buffers = 1
Define *FS_Fg = SDL3::CreateGPUShader(*Dev, @FgInfo)

If *VS = 0 Or *FS_Bg = 0 Or *FS_Fg = 0
    MessageRequester("Pure_SDL3", "Shader creation failed: " + SDL3::GetError()) : End
EndIf


; ---- Pipelines -----------------------------------------------------------
Define VBufDesc.SDL3::SDL_GPUVertexBufferDescription
VBufDesc\slot       = 0
VBufDesc\pitch      = SizeOf(Vertex2D)
VBufDesc\input_rate = SDL3::#SDL_GPU_VERTEXINPUTRATE_VERTEX

Dim VAttrs.SDL3::SDL_GPUVertexAttribute(1)
VAttrs(0)\location = 0 : VAttrs(0)\buffer_slot = 0 : VAttrs(0)\format = SDL3::#SDL_GPU_VERTEXELEMENTFORMAT_FLOAT2 : VAttrs(0)\offset = 0
VAttrs(1)\location = 1 : VAttrs(1)\buffer_slot = 0 : VAttrs(1)\format = SDL3::#SDL_GPU_VERTEXELEMENTFORMAT_FLOAT2 : VAttrs(1)\offset = 8

; Two color-target descriptions: normal (writes RGBA) and "no-color" (write mask = 0).
Define CTDescNormal.SDL3::SDL_GPUColorTargetDescription
CTDescNormal\format = SwapFormat

Define CTDescNoColor.SDL3::SDL_GPUColorTargetDescription
CTDescNoColor\format = SwapFormat
CTDescNoColor\blend_state\enable_color_write_mask = #True
CTDescNoColor\blend_state\color_write_mask        = 0          ; nothing reaches the swapchain

; Shared base pipeline info; we tweak the depth-stencil state and color target
; description for each of the three variants below.
Define PI.SDL3::SDL_GPUGraphicsPipelineCreateInfo
PI\vertex_shader   = *VS
PI\vertex_input_state\vertex_buffer_descriptions = @VBufDesc
PI\vertex_input_state\num_vertex_buffers     = 1
PI\vertex_input_state\vertex_attributes      = @VAttrs(0)
PI\vertex_input_state\num_vertex_attributes  = 2
PI\primitive_type                     = SDL3::#SDL_GPU_PRIMITIVETYPE_TRIANGLELIST
PI\rasterizer_state\fill_mode         = SDL3::#SDL_GPU_FILLMODE_FILL
PI\rasterizer_state\cull_mode         = SDL3::#SDL_GPU_CULLMODE_NONE
PI\rasterizer_state\enable_depth_clip = #True
PI\multisample_state\sample_count     = SDL3::#SDL_GPU_SAMPLECOUNT_1
PI\target_info\num_color_targets         = 1
PI\target_info\depth_stencil_format      = DepthFormat
PI\target_info\has_depth_stencil_target  = #True

; ----- Pipeline 1: BACKGROUND (no stencil, color writes on) -----
PI\fragment_shader = *FS_Bg
PI\target_info\color_target_descriptions = @CTDescNormal
PI\depth_stencil_state\enable_depth_test    = #False
PI\depth_stencil_state\enable_depth_write   = #False
PI\depth_stencil_state\enable_stencil_test  = #False
Define *PipelineBG = SDL3::CreateGPUGraphicsPipeline(*Dev, @PI)

; ----- Pipeline 2: STENCIL MASK (color writes off, write 1 to stencil) -----
PI\fragment_shader = *FS_Bg                                ; FS output is discarded
PI\target_info\color_target_descriptions = @CTDescNoColor
PI\depth_stencil_state\enable_stencil_test               = #True
PI\depth_stencil_state\compare_mask                      = $FF
PI\depth_stencil_state\write_mask                        = $FF
PI\depth_stencil_state\front_stencil_state\compare_op    = SDL3::#SDL_GPU_COMPAREOP_ALWAYS
PI\depth_stencil_state\front_stencil_state\pass_op       = SDL3::#SDL_GPU_STENCILOP_REPLACE
PI\depth_stencil_state\front_stencil_state\fail_op       = SDL3::#SDL_GPU_STENCILOP_KEEP
PI\depth_stencil_state\front_stencil_state\depth_fail_op = SDL3::#SDL_GPU_STENCILOP_KEEP
PI\depth_stencil_state\back_stencil_state\compare_op     = SDL3::#SDL_GPU_COMPAREOP_ALWAYS
PI\depth_stencil_state\back_stencil_state\pass_op        = SDL3::#SDL_GPU_STENCILOP_REPLACE
PI\depth_stencil_state\back_stencil_state\fail_op        = SDL3::#SDL_GPU_STENCILOP_KEEP
PI\depth_stencil_state\back_stencil_state\depth_fail_op  = SDL3::#SDL_GPU_STENCILOP_KEEP
Define *PipelineMask = SDL3::CreateGPUGraphicsPipeline(*Dev, @PI)

; ----- Pipeline 3: FOREGROUND (color writes on, only where stencil = 1) -----
PI\fragment_shader = *FS_Fg
PI\target_info\color_target_descriptions = @CTDescNormal
PI\depth_stencil_state\write_mask                        = 0     ; don't touch stencil now
PI\depth_stencil_state\front_stencil_state\compare_op    = SDL3::#SDL_GPU_COMPAREOP_EQUAL
PI\depth_stencil_state\front_stencil_state\pass_op       = SDL3::#SDL_GPU_STENCILOP_KEEP
PI\depth_stencil_state\back_stencil_state\compare_op     = SDL3::#SDL_GPU_COMPAREOP_EQUAL
PI\depth_stencil_state\back_stencil_state\pass_op        = SDL3::#SDL_GPU_STENCILOP_KEEP
Define *PipelineFG = SDL3::CreateGPUGraphicsPipeline(*Dev, @PI)

If *PipelineBG = 0 Or *PipelineMask = 0 Or *PipelineFG = 0
    MessageRequester("Pure_SDL3", "Pipeline creation failed: " + SDL3::GetError()) : End
EndIf


; ---- Geometry: full-screen quad + 5-point star --------------------------
Define QuadVertCount  = 4
Define QuadIndexCount = 6
Define StarVertCount  = 11           ; 1 center + 5 outer + 5 inner
Define StarIndexCount = 30           ; 10 triangles

Define QuadVertSize  = QuadVertCount  * SizeOf(Vertex2D)
Define QuadIndexSize = QuadIndexCount * 2
Define StarVertSize  = StarVertCount  * SizeOf(Vertex2D)
Define StarIndexSize = StarIndexCount * 2

Define QVBI.SDL3::SDL_GPUBufferCreateInfo
QVBI\usage = SDL3::#SDL_GPU_BUFFERUSAGE_VERTEX : QVBI\size = QuadVertSize
Define *QuadVB = SDL3::CreateGPUBuffer(*Dev, @QVBI)
Define QIBI.SDL3::SDL_GPUBufferCreateInfo
QIBI\usage = SDL3::#SDL_GPU_BUFFERUSAGE_INDEX : QIBI\size = QuadIndexSize
Define *QuadIB = SDL3::CreateGPUBuffer(*Dev, @QIBI)

Define SVBI.SDL3::SDL_GPUBufferCreateInfo
SVBI\usage = SDL3::#SDL_GPU_BUFFERUSAGE_VERTEX : SVBI\size = StarVertSize
Define *StarVB = SDL3::CreateGPUBuffer(*Dev, @SVBI)
Define SIBI.SDL3::SDL_GPUBufferCreateInfo
SIBI\usage = SDL3::#SDL_GPU_BUFFERUSAGE_INDEX : SIBI\size = StarIndexSize
Define *StarIB = SDL3::CreateGPUBuffer(*Dev, @SIBI)


; ---- Depth-stencil texture ----------------------------------------------
Define DTCI.SDL3::SDL_GPUTextureCreateInfo
DTCI\type   = SDL3::#SDL_GPU_TEXTURETYPE_2D
DTCI\format = DepthFormat
DTCI\usage  = SDL3::#SDL_GPU_TEXTUREUSAGE_DEPTH_STENCIL_TARGET
DTCI\width  = WinW : DTCI\height = WinH
DTCI\layer_count_or_depth = 1
DTCI\num_levels   = 1
DTCI\sample_count = SDL3::#SDL_GPU_SAMPLECOUNT_1
Define *DepthTex = SDL3::CreateGPUTexture(*Dev, @DTCI)
SDL3::SetGPUTextureName(*Dev, *DepthTex, "depthstencil")
Define DepthTexW = WinW
Define DepthTexH = WinH


; ---- Upload all 4 buffers in a single transfer/copy pass ----------------
Define StageTotal = QuadVertSize + QuadIndexSize + StarVertSize + StarIndexSize
Define TBI.SDL3::SDL_GPUTransferBufferCreateInfo
TBI\usage = SDL3::#SDL_GPU_TRANSFERBUFFERUSAGE_UPLOAD
TBI\size  = StageTotal
Define *TBuf = SDL3::CreateGPUTransferBuffer(*Dev, @TBI)
Define *Stage = SDL3::MapGPUTransferBuffer(*Dev, *TBuf, #False)

; Quad: spans NDC [-1, +1]x[-1, +1]. UV (0,0) at top-left, (1,1) bottom-right.
;       D3D NDC has +y up, so top is y=+1.
Define *QV.Vertex2D = *Stage
*QV\x = -1.0 : *QV\y =  1.0 : *QV\u = 0.0 : *QV\v = 0.0    ; 0 top-left
*QV + SizeOf(Vertex2D)
*QV\x =  1.0 : *QV\y =  1.0 : *QV\u = 1.0 : *QV\v = 0.0    ; 1 top-right
*QV + SizeOf(Vertex2D)
*QV\x =  1.0 : *QV\y = -1.0 : *QV\u = 1.0 : *QV\v = 1.0    ; 2 bottom-right
*QV + SizeOf(Vertex2D)
*QV\x = -1.0 : *QV\y = -1.0 : *QV\u = 0.0 : *QV\v = 1.0    ; 3 bottom-left

Define *QI.Word = *Stage + QuadVertSize
PokeW(*QI + 0, 0)  : PokeW(*QI + 2, 1)  : PokeW(*QI + 4, 2)
PokeW(*QI + 6, 0)  : PokeW(*QI + 8, 2)  : PokeW(*QI + 10, 3)

; Star: 5-point. Outer radius 1.0, inner radius 0.4. Center at (0,0).
;       Local space - the vertex shader's MVP will scale + rotate.
Define *SV.Vertex2D = *Stage + QuadVertSize + QuadIndexSize
*SV\x = 0.0 : *SV\y = 0.0 : *SV\u = 0.5 : *SV\v = 0.5      ; 0 center
*SV + SizeOf(Vertex2D)
Define i
For i = 0 To 4
    Define Angle.f = #PI / 2.0 + i * (2.0 * #PI / 5.0)     ; first outer point at top
    *SV\x = Cos(Angle) : *SV\y = Sin(Angle)
    *SV\u = (*SV\x + 1.0) * 0.5
    *SV\v = (1.0 - *SV\y) * 0.5
    *SV + SizeOf(Vertex2D)
Next
For i = 0 To 4
    Define Angle2.f = #PI / 2.0 + #PI / 5.0 + i * (2.0 * #PI / 5.0)
    *SV\x = Cos(Angle2) * 0.4 : *SV\y = Sin(Angle2) * 0.4
    *SV\u = (*SV\x + 1.0) * 0.5
    *SV\v = (1.0 - *SV\y) * 0.5
    *SV + SizeOf(Vertex2D)
Next

; Star indices (triangle list, center-fan style):
;   verts: 0=center, 1..5=outer, 6..10=inner.
;   walk around CCW: outer[i] -> inner[i] -> outer[i+1] ...
DataSection
    StarIndices:
    Data.w  0, 1, 6,    0, 6, 2
    Data.w  0, 2, 7,    0, 7, 3
    Data.w  0, 3, 8,    0, 8, 4
    Data.w  0, 4, 9,    0, 9, 5
    Data.w  0, 5, 10,   0, 10, 1
EndDataSection
CopyMemory(?StarIndices, *Stage + QuadVertSize + QuadIndexSize + StarVertSize, StarIndexSize)

SDL3::UnmapGPUTransferBuffer(*Dev, *TBuf)


; ---- Issue uploads ------------------------------------------------------
Define *UpCmd = SDL3::AcquireGPUCommandBuffer(*Dev)
Define *Copy  = SDL3::BeginGPUCopyPass(*UpCmd)

Define SrcLoc.SDL3::SDL_GPUTransferBufferLocation
Define DstReg.SDL3::SDL_GPUBufferRegion

SrcLoc\transfer_buffer = *TBuf : SrcLoc\offset = 0
DstReg\buffer = *QuadVB : DstReg\offset = 0 : DstReg\size = QuadVertSize
SDL3::UploadToGPUBuffer(*Copy, @SrcLoc, @DstReg, #False)

SrcLoc\offset = QuadVertSize
DstReg\buffer = *QuadIB : DstReg\size = QuadIndexSize
SDL3::UploadToGPUBuffer(*Copy, @SrcLoc, @DstReg, #False)

SrcLoc\offset = QuadVertSize + QuadIndexSize
DstReg\buffer = *StarVB : DstReg\size = StarVertSize
SDL3::UploadToGPUBuffer(*Copy, @SrcLoc, @DstReg, #False)

SrcLoc\offset = QuadVertSize + QuadIndexSize + StarVertSize
DstReg\buffer = *StarIB : DstReg\size = StarIndexSize
SDL3::UploadToGPUBuffer(*Copy, @SrcLoc, @DstReg, #False)

SDL3::EndGPUCopyPass(*Copy)
SDL3::SubmitGPUCommandBuffer(*UpCmd)
SDL3::ReleaseGPUTransferBuffer(*Dev, *TBuf)


; ---- Matrix helpers -----------------------------------------------------
Procedure SetIdentity(*M.MVPUniform)
    *M\m00 = 1.0 : *M\m01 = 0.0 : *M\m02 = 0.0 : *M\m03 = 0.0
    *M\m10 = 0.0 : *M\m11 = 1.0 : *M\m12 = 0.0 : *M\m13 = 0.0
    *M\m20 = 0.0 : *M\m21 = 0.0 : *M\m22 = 1.0 : *M\m23 = 0.0
    *M\m30 = 0.0 : *M\m31 = 0.0 : *M\m32 = 0.0 : *M\m33 = 1.0
EndProcedure

Procedure SetStarMatrix(*M.MVPUniform, Angle.f, Scale.f, WinW.l, WinH.l)
    ; 2D rotate around Z, scale uniformly, then correct for aspect so the star
    ; stays round regardless of window shape.
    Protected sx.f = 1.0 : Protected sy.f = 1.0
    If WinW >= WinH
        sx = WinH / WinW          ; wide window -> shrink X
    Else
        sy = WinW / WinH          ; tall window -> shrink Y
    EndIf
    Protected c.f = Cos(Angle) * Scale
    Protected s.f = Sin(Angle) * Scale
    *M\m00 =  c * sx : *M\m01 = -s * sx : *M\m02 = 0.0 : *M\m03 = 0.0
    *M\m10 =  s * sy : *M\m11 =  c * sy : *M\m12 = 0.0 : *M\m13 = 0.0
    *M\m20 =  0.0    : *M\m21 =  0.0    : *M\m22 = 1.0 : *M\m23 = 0.0
    *M\m30 =  0.0    : *M\m31 =  0.0    : *M\m32 = 0.0 : *M\m33 = 1.0
EndProcedure


; ---- Render loop --------------------------------------------------------
Define Event.SDL3::SDL_Event
Define Running.b   = #True
Define MaskOn.b    = #True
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
                    Case SDL3::#SDL_SCANCODE_M
                        MaskOn ! 1
                EndSelect
            Case SDL3::#SDL_EVENT_WINDOW_RESIZED, SDL3::#SDL_EVENT_WINDOW_PIXEL_SIZE_CHANGED
                Define NewW.l, NewH.l
                SDL3::GetWindowSizeInPixels(*Win, @NewW, @NewH)
                If NewW > 0 And NewH > 0 And (NewW <> DepthTexW Or NewH <> DepthTexH)
                    SDL3::WaitForGPUIdle(*Dev)
                    SDL3::ReleaseGPUTexture(*Dev, *DepthTex)
                    DTCI\width = NewW : DTCI\height = NewH
                    *DepthTex = SDL3::CreateGPUTexture(*Dev, @DTCI)
                    SDL3::SetGPUTextureName(*Dev, *DepthTex, "depthstencil")
                    DepthTexW = NewW : DepthTexH = NewH
                EndIf
        EndSelect
    Wend

    Define T.f = (ElapsedMilliseconds() - StartTime) / 1000.0
    Define CurW.l, CurH.l
    SDL3::GetWindowSizeInPixels(*Win, @CurW, @CurH)

    Define TU.TimeUniform : TU\time = T
    Define M_Identity.MVPUniform : SetIdentity(@M_Identity)
    Define M_Star.MVPUniform     : SetStarMatrix(@M_Star, T * 0.8, 0.6, CurW, CurH)

    Define *Cmd = SDL3::AcquireGPUCommandBuffer(*Dev)
    If *Cmd
        ; one global frag uniform (time) used by both bg + fg fragment shaders
        SDL3::PushGPUFragmentUniformData(*Cmd, 0, @TU, SizeOf(TimeUniform))

        Define *SwapTex = 0
        Define SwapW.l, SwapH.l
        If SDL3::WaitAndAcquireGPUSwapchainTexture(*Cmd, *Win, @*SwapTex, @SwapW, @SwapH) And *SwapTex
            Define CT.SDL3::SDL_GPUColorTargetInfo
            CT\texture        = *SwapTex
            CT\clear_color\r  = 0.0 : CT\clear_color\g = 0.0 : CT\clear_color\b = 0.0 : CT\clear_color\a = 1.0
            CT\load_op        = SDL3::#SDL_GPU_LOADOP_CLEAR
            CT\store_op       = SDL3::#SDL_GPU_STOREOP_STORE

            Define DT.SDL3::SDL_GPUDepthStencilTargetInfo
            DT\texture          = *DepthTex
            DT\clear_depth      = 1.0
            DT\clear_stencil    = 0
            DT\load_op          = SDL3::#SDL_GPU_LOADOP_DONT_CARE
            DT\store_op         = SDL3::#SDL_GPU_STOREOP_DONT_CARE
            DT\stencil_load_op  = SDL3::#SDL_GPU_LOADOP_CLEAR
            DT\stencil_store_op = SDL3::#SDL_GPU_STOREOP_DONT_CARE

            Define *Pass = SDL3::BeginGPURenderPass(*Cmd, @CT, 1, @DT)
            If *Pass
                Define QBind.SDL3::SDL_GPUBufferBinding
                Define QIBind.SDL3::SDL_GPUBufferBinding
                Define SBind.SDL3::SDL_GPUBufferBinding
                Define SIBind.SDL3::SDL_GPUBufferBinding
                QBind\buffer  = *QuadVB : QBind\offset  = 0
                QIBind\buffer = *QuadIB : QIBind\offset = 0
                SBind\buffer  = *StarVB : SBind\offset  = 0
                SIBind\buffer = *StarIB : SIBind\offset = 0

                ; ----- 1) Background -----
                SDL3::BindGPUGraphicsPipeline(*Pass, *PipelineBG)
                SDL3::PushGPUVertexUniformData(*Cmd, 0, @M_Identity, SizeOf(MVPUniform))
                SDL3::BindGPUVertexBuffers(*Pass, 0, @QBind, 1)
                SDL3::BindGPUIndexBuffer(*Pass, @QIBind, SDL3::#SDL_GPU_INDEXELEMENTSIZE_16BIT)
                SDL3::DrawGPUIndexedPrimitives(*Pass, QuadIndexCount, 1, 0, 0, 0)

                If MaskOn
                    ; ----- 2) Star -> stencil = 1 -----
                    SDL3::BindGPUGraphicsPipeline(*Pass, *PipelineMask)
                    SDL3::SetGPUStencilReference(*Pass, 1)
                    SDL3::PushGPUVertexUniformData(*Cmd, 0, @M_Star, SizeOf(MVPUniform))
                    SDL3::BindGPUVertexBuffers(*Pass, 0, @SBind, 1)
                    SDL3::BindGPUIndexBuffer(*Pass, @SIBind, SDL3::#SDL_GPU_INDEXELEMENTSIZE_16BIT)
                    SDL3::DrawGPUIndexedPrimitives(*Pass, StarIndexCount, 1, 0, 0, 0)

                    ; ----- 3) Foreground only where stencil = 1 -----
                    SDL3::BindGPUGraphicsPipeline(*Pass, *PipelineFG)
                    SDL3::SetGPUStencilReference(*Pass, 1)
                    SDL3::PushGPUVertexUniformData(*Cmd, 0, @M_Identity, SizeOf(MVPUniform))
                    SDL3::BindGPUVertexBuffers(*Pass, 0, @QBind, 1)
                    SDL3::BindGPUIndexBuffer(*Pass, @QIBind, SDL3::#SDL_GPU_INDEXELEMENTSIZE_16BIT)
                    SDL3::DrawGPUIndexedPrimitives(*Pass, QuadIndexCount, 1, 0, 0, 0)
                EndIf

                SDL3::EndGPURenderPass(*Pass)
            EndIf
        EndIf
        SDL3::SubmitGPUCommandBuffer(*Cmd)
    EndIf
Wend


; ---- Cleanup -------------------------------------------------------------
SDL3::WaitForGPUIdle(*Dev)
SDL3::ReleaseGPUTexture(*Dev, *DepthTex)
SDL3::ReleaseGPUBuffer(*Dev, *StarIB)
SDL3::ReleaseGPUBuffer(*Dev, *StarVB)
SDL3::ReleaseGPUBuffer(*Dev, *QuadIB)
SDL3::ReleaseGPUBuffer(*Dev, *QuadVB)
SDL3::ReleaseGPUGraphicsPipeline(*Dev, *PipelineFG)
SDL3::ReleaseGPUGraphicsPipeline(*Dev, *PipelineMask)
SDL3::ReleaseGPUGraphicsPipeline(*Dev, *PipelineBG)
SDL3::ReleaseGPUShader(*Dev, *FS_Fg)
SDL3::ReleaseGPUShader(*Dev, *FS_Bg)
SDL3::ReleaseGPUShader(*Dev, *VS)
FreeMemory(*EntryPoint)
SDL3::ReleaseWindowFromGPUDevice(*Dev, *Win)
SDL3::DestroyGPUDevice(*Dev)
SDL3::DestroyWindow(*Win)
SDL3::Quit()
SDL3::UnloadLibrary()
