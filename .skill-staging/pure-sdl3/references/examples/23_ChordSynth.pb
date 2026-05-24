; ---------------------------------------------------------------------------
;   Smoke test #23 - Audio Phase C: 3-voice chord synth.
;
;   Shows:
;     * OpenAudioDevice / CloseAudioDevice (explicit device handle, not the
;       OpenAudioDeviceStream shortcut we used in earlier demos).
;     * CreateAudioStream per voice + BindAudioStreams(*array*, 3) to bind
;       them all to one device in a single call. SDL mixes them automatically.
;     * SetAudioStreamGain per stream - root C is louder, top G softer.
;     * SetAudioStreamFrequencyRatio - mid-playback pitch slide on the G voice.
;
;   Timeline (~6 s total):
;     0.0 - 2.0 s : steady C-major triad (C4 + E4 + G4)
;     2.0 - 4.0 s : G voice slides up by ~1 octave-ish and back (freq ratio)
;     4.0 - 5.5 s : linear fade-out of all three stream gains
; ---------------------------------------------------------------------------

EnableExplicit

IncludePath #PB_Compiler_FilePath + "../Modules"
IncludeFile "SDL3.pbi"

CompilerIf #PB_Compiler_32Bit
    CompilerError "32 bits isn't supported"
CompilerEndIf

If OpenConsole() = 0 : MessageRequester("Pure_SDL3", "Failed to open console") : End : EndIf

If Not SDL3::LoadLibrary(#PB_Compiler_FilePath + "../SDL3.dll")
    PrintN("Failed to load SDL3.dll") : Input() : End
EndIf
If Not SDL3::Init(SDL3::#SDL_INIT_AUDIO)
    PrintN("SDL_Init failed: " + SDL3::GetError()) : Input() : End
EndIf

PrintN("Audio driver: " + SDL3::GetCurrentAudioDriver())

; --- Open the default device explicitly. Spec NULL means "use the device's
; --- preferred format"; we'll then check / set our streams to a known spec.
Define DevID.l = SDL3::OpenAudioDevice(SDL3::#SDL_AUDIO_DEVICE_DEFAULT_PLAYBACK, 0)
If DevID = 0
    PrintN("OpenAudioDevice failed: " + SDL3::GetError()) : Input() : End
EndIf
PrintN("Opened device: " + Chr(34) + SDL3::GetAudioDeviceName(DevID) + Chr(34) + " (ID " + Str(DevID) + ")")
PrintN("  physical    : " + Str(SDL3::IsAudioDevicePhysical(DevID)))
PrintN("  playback    : " + Str(SDL3::IsAudioDevicePlayback(DevID)))
PrintN("  device gain : " + StrF(SDL3::GetAudioDeviceGain(DevID), 3))

; --- Common spec for all 3 voices.
Define Spec.SDL3::SDL_AudioSpec
Spec\format   = SDL3::#SDL_AUDIO_F32
Spec\channels = 1
Spec\freq     = 48000

Define DurationSec.f = 6.0
Define SampleCount.l = Int(Spec\freq * DurationSec)
Define ByteLen.l     = SampleCount * 4
Define TwoPi.f       = 2.0 * #PI

; --- Generate a sine buffer for one voice into a freshly allocated block.
Procedure.i MakeSineBuffer(Freq.f, SampleRate.l, SampleCount.l)
    Protected *Buf = AllocateMemory(SampleCount * 4)
    If *Buf = 0 : ProcedureReturn 0 : EndIf
    Protected TwoPi.f      = 2.0 * #PI
    Protected AttackSamps.f  = SampleRate / 200.0     ; ~5 ms in
    Protected ReleaseSamps.f = SampleRate / 200.0     ; ~5 ms tail (long fade is done via gain below)
    Protected i
    For i = 0 To SampleCount - 1
        Protected Sample.f = 0.30 * Sin(TwoPi * Freq * i / SampleRate)
        If i < AttackSamps
            Sample = Sample * (i / AttackSamps)
        ElseIf i > SampleCount - ReleaseSamps
            Protected Tail.f = SampleCount - i
            Sample = Sample * (Tail / ReleaseSamps)
        EndIf
        PokeF(*Buf + i * 4, Sample)
    Next
    ProcedureReturn *Buf
EndProcedure

; --- Build the 3 voices: C4 root, E4 third, G4 fifth.
Define *BufC = MakeSineBuffer(261.63, Spec\freq, SampleCount)
Define *BufE = MakeSineBuffer(329.63, Spec\freq, SampleCount)
Define *BufG = MakeSineBuffer(392.00, Spec\freq, SampleCount)

; --- Create 3 streams (src spec = dst spec; SDL will mix at the device).
Define *StreamC = SDL3::CreateAudioStream(@Spec, @Spec)
Define *StreamE = SDL3::CreateAudioStream(@Spec, @Spec)
Define *StreamG = SDL3::CreateAudioStream(@Spec, @Spec)
If *StreamC = 0 Or *StreamE = 0 Or *StreamG = 0
    PrintN("CreateAudioStream failed: " + SDL3::GetError()) : Input() : End
EndIf

; --- Bind all three to the device in one call.
Define StreamArray.i
Dim Streams.i(2)
Streams(0) = *StreamC
Streams(1) = *StreamE
Streams(2) = *StreamG
If Not SDL3::BindAudioStreams(DevID, @Streams(0), 3)
    PrintN("BindAudioStreams failed: " + SDL3::GetError()) : Input() : End
EndIf

; --- Per-voice initial gain (root loudest -> richer triad).
SDL3::SetAudioStreamGain(*StreamC, 0.8)
SDL3::SetAudioStreamGain(*StreamE, 0.6)
SDL3::SetAudioStreamGain(*StreamG, 0.5)
PrintN("Initial gains: C=" + StrF(SDL3::GetAudioStreamGain(*StreamC), 2) + "  E=" + StrF(SDL3::GetAudioStreamGain(*StreamE), 2) + "  G=" + StrF(SDL3::GetAudioStreamGain(*StreamG), 2))

; --- Push samples + flush so SDL doesn't wait for more.
SDL3::PutAudioStreamData(*StreamC, *BufC, ByteLen)
SDL3::PutAudioStreamData(*StreamE, *BufE, ByteLen)
SDL3::PutAudioStreamData(*StreamG, *BufG, ByteLen)
SDL3::FlushAudioStream(*StreamC)
SDL3::FlushAudioStream(*StreamE)
SDL3::FlushAudioStream(*StreamG)

; --- Devices opened via SDL_OpenAudioDevice start UNPAUSED, but ones via
; --- OpenAudioDeviceStream start paused. We're using the explicit form here,
; --- so playback should start as soon as we bound the streams. Be defensive.
If SDL3::AudioStreamDevicePaused(*StreamC)
    SDL3::ResumeAudioStreamDevice(*StreamC)
EndIf

PrintN("Playing chord...")

; --- Timeline animation.
Define StartTime.q = ElapsedMilliseconds()
Define T.f
Repeat
    Delay(20)
    T = (ElapsedMilliseconds() - StartTime) / 1000.0

    If T < 2.0
        ; steady chord - nothing to animate
    ElseIf T < 4.0
        ; G voice pitch slide: ratio sweeps 1.0 -> 1.5 -> 1.0 across 2 s
        Define Phase.f = (T - 2.0) / 2.0           ; 0..1
        Define Ratio.f
        If Phase < 0.5
            Ratio = 1.0 + Phase * 2.0 * 0.5         ; 1.0 -> 1.5
        Else
            Ratio = 1.5 - (Phase - 0.5) * 2.0 * 0.5 ; 1.5 -> 1.0
        EndIf
        SDL3::SetAudioStreamFrequencyRatio(*StreamG, Ratio)
    ElseIf T < 5.5
        ; fade-out all gains: 0.8/0.6/0.5 -> 0 over 1.5 s
        Define Fade.f = 1.0 - (T - 4.0) / 1.5
        If Fade < 0 : Fade = 0 : EndIf
        SDL3::SetAudioStreamGain(*StreamC, 0.8 * Fade)
        SDL3::SetAudioStreamGain(*StreamE, 0.6 * Fade)
        SDL3::SetAudioStreamGain(*StreamG, 0.5 * Fade)
    EndIf
Until T >= 5.7

PrintN("Done. Final freq ratio on G voice: " + StrF(SDL3::GetAudioStreamFrequencyRatio(*StreamG), 3))

; --- Cleanup: unbind, destroy, close device.
Dim StreamsForUnbind.i(2)
StreamsForUnbind(0) = *StreamC
StreamsForUnbind(1) = *StreamE
StreamsForUnbind(2) = *StreamG
SDL3::UnbindAudioStreams(@StreamsForUnbind(0), 3)

SDL3::DestroyAudioStream(*StreamC)
SDL3::DestroyAudioStream(*StreamE)
SDL3::DestroyAudioStream(*StreamG)
SDL3::CloseAudioDevice(DevID)

FreeMemory(*BufC)
FreeMemory(*BufE)
FreeMemory(*BufG)

SDL3::Quit()
SDL3::UnloadLibrary()
CloseConsole()
