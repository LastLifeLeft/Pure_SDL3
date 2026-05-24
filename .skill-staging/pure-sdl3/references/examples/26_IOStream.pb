; ---------------------------------------------------------------------------
;   Smoke test #26 - IOStream (SDL_iostream.h).
;
;   Two scenarios in one demo:
;
;     A) "Asset embedded in the exe" - we IncludeBinary a WAV file into the
;        PB executable, wrap the embedded bytes in an SDL_IOFromConstMem
;        stream, and hand that to SDL_LoadWAV_IO. No file on disk needed at
;        runtime. This is the killer feature of IOStream: any SDL loader
;        that has an `_IO` variant can read from arbitrary memory.
;
;     B) "Save data via dynamic memory" - we create an SDL_IOFromDynamicMem
;        stream, write a fake save-game record using the typed helpers
;        (WriteU32LE / WriteU16LE / WriteU8 / WriteS64LE / WriteIO for raw
;        bytes), seek back to the start, read it back, and print the
;        contents to prove it round-trips correctly. The same code would
;        write to a file - just swap the IOFromDynamicMem call for IOFromFile.
; ---------------------------------------------------------------------------

EnableExplicit

IncludePath #PB_Compiler_FilePath + "../Modules"
IncludeFile "SDL3.pbi"

CompilerIf #PB_Compiler_32Bit
    CompilerError "32 bits isn't supported"
CompilerEndIf

IncludePath #PB_Compiler_FilePath
DataSection
    EmbedWavStart: : IncludeBinary "26_IOStream/embed.wav" : EmbedWavEnd:
EndDataSection

If OpenConsole() = 0 : MessageRequester("Pure_SDL3", "Failed to open console") : End : EndIf

If Not SDL3::LoadLibrary(#PB_Compiler_FilePath + "../SDL3.dll")
    PrintN("Failed to load SDL3.dll") : Input() : End
EndIf
If Not SDL3::Init(SDL3::#SDL_INIT_AUDIO)
    PrintN("SDL_Init failed: " + SDL3::GetError()) : Input() : End
EndIf


; =========================================================================
; Scenario A: load and play a WAV that was IncludeBinary'd into the exe.
; =========================================================================
PrintN("--- A) Embedded WAV via IOFromConstMem + LoadWAV_IO ---")

Define WavSize.q = ?EmbedWavEnd - ?EmbedWavStart
PrintN("Embedded WAV size: " + Str(WavSize) + " bytes")

; Wrap the embedded bytes as a read-only SDL_IOStream.
Define *MemIO = SDL3::IOFromConstMem(?EmbedWavStart, WavSize)
If *MemIO = 0
    PrintN("IOFromConstMem failed: " + SDL3::GetError()) : Input() : End
EndIf

; Decode + close the stream in one shot (closeio = #True).
Define WavSpec.SDL3::SDL_AudioSpec
Define *OutBuf.Integer = AllocateMemory(SizeOf(Integer))
Define *OutLen.Long    = AllocateMemory(SizeOf(Long))

If Not SDL3::LoadWAV_IO(*MemIO, #True, @WavSpec, *OutBuf, *OutLen)
    PrintN("LoadWAV_IO failed: " + SDL3::GetError()) : Input() : End
EndIf

Define *WavSamples = *OutBuf\i
Define WavByteLen.l = *OutLen\l
PrintN("Decoded from memory:  " + SDL3::GetAudioFormatName(WavSpec\format) + " / " + Str(WavSpec\channels) + " ch / " + Str(WavSpec\freq) + " Hz / " + Str(WavByteLen) + " bytes")

Define *AStream = SDL3::OpenAudioDeviceStream(SDL3::#SDL_AUDIO_DEVICE_DEFAULT_PLAYBACK, @WavSpec, 0, 0)
If *AStream = 0
    PrintN("OpenAudioDeviceStream failed: " + SDL3::GetError()) : Input() : End
EndIf
SDL3::PutAudioStreamData(*AStream, *WavSamples, WavByteLen)
SDL3::FlushAudioStream(*AStream)
SDL3::ResumeAudioStreamDevice(*AStream)
PrintN("Playing...")
Repeat
    SDL3::DelayMs(50)
Until SDL3::GetAudioStreamQueued(*AStream) = 0
SDL3::DelayMs(200)
PrintN("Done.")

SDL3::DestroyAudioStream(*AStream)
SDL3::FreeMem(*WavSamples)
FreeMemory(*OutBuf)
FreeMemory(*OutLen)


; =========================================================================
; Scenario B: write + read a save-game record via IOFromDynamicMem.
; =========================================================================
PrintN("")
PrintN("--- B) Dynamic-memory save record via typed Read/Write helpers ---")

Define *DynIO = SDL3::IOFromDynamicMem()
If *DynIO = 0
    PrintN("IOFromDynamicMem failed: " + SDL3::GetError()) : Input() : End
EndIf

; Pretend save schema:
;   Uint32 magic        = "SAVE" (0x45564153 little-endian)
;   Uint16 version      = 1
;   Uint8  level        = 7
;   Uint8  padding      = 0
;   Sint32 score        = -1234567
;   Sint64 timestamp_ns = some large quad
;   8 bytes player_name = "PURE_SDL"     (raw via WriteIO)
SDL3::WriteU32LE(*DynIO, $45564153)
SDL3::WriteU16LE(*DynIO, 1)
SDL3::WriteU8(*DynIO, 7)
SDL3::WriteU8(*DynIO, 0)
SDL3::WriteS32LE(*DynIO, -1234567)
SDL3::WriteS64LE(*DynIO, 1234567890123456)
Define *NameBuf = AllocateMemory(8)
PokeS(*NameBuf, "PURE_SDL", 8, #PB_Ascii)
SDL3::WriteIO(*DynIO, *NameBuf, 8)
FreeMemory(*NameBuf)
SDL3::FlushIO(*DynIO)

Define SavedLen.q = SDL3::TellIO(*DynIO)
PrintN("Wrote save record: " + Str(SavedLen) + " bytes")

; Rewind and read it back.
SDL3::SeekIO(*DynIO, 0, SDL3::#SDL_IO_SEEK_SET)

Define Magic.l, Version.u, Level.a, Pad.a, Score.l, Timestamp.q
SDL3::ReadU32LE(*DynIO, @Magic)
SDL3::ReadU16LE(*DynIO, @Version)
SDL3::ReadU8(*DynIO, @Level)
SDL3::ReadU8(*DynIO, @Pad)
SDL3::ReadS32LE(*DynIO, @Score)
SDL3::ReadS64LE(*DynIO, @Timestamp)
Define NameBuf2.s = Space(8)
Define *NameDst = AllocateMemory(9)              ; +1 for the null terminator we'll add
SDL3::ReadIO(*DynIO, *NameDst, 8)
PokeB(*NameDst + 8, 0)
NameBuf2 = PeekS(*NameDst, 8, #PB_Ascii)
FreeMemory(*NameDst)

; "SAVE" reversed in memory (little-endian) -> S(0x53) A(0x41) V(0x56) E(0x45)
PrintN("Read back:")
PrintN("  magic       = $" + RSet(Hex(Magic), 8, "0") + "  (expected $45564153 = 'SAVE')")
PrintN("  version     = " + Str(Version))
PrintN("  level       = " + Str(Level))
PrintN("  score       = " + Str(Score))
PrintN("  timestamp   = " + Str(Timestamp))
PrintN("  player_name = '" + NameBuf2 + "'")
PrintN("  final pos   = " + Str(SDL3::TellIO(*DynIO)) + " / size = " + Str(SDL3::GetIOSize(*DynIO)))

SDL3::CloseIO(*DynIO)
SDL3::Quit()
SDL3::UnloadLibrary()
CloseConsole()
