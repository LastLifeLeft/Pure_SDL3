; ---------------------------------------------------------------------------
;   Smoke test #24 - Audio Phase D: callback-driven police siren.
;
;   Shows:
;     * SetAudioStreamGetCallback: SDL calls our ProcedureC whenever the
;       stream is hungry. We synthesise samples on the fly - the main thread
;       never pushes any data.
;     * Audio thread vs main thread: persistent phase + LFO state lives in
;       module globals so the callback can keep going across calls.
;     * SDL_OpenAudioDeviceStream still works for the device-side setup; the
;       only difference here is who writes the data.
;
;   What you hear: a continuous 1 Hz wee-woo sweep between ~500 Hz and ~900 Hz
;   for ~6 seconds. Pure callback synthesis - no PutAudioStreamData anywhere.
;
;   Build: the PB compiler must be invoked with --thread because SDL fires the
;   callback on its own audio thread.
; ---------------------------------------------------------------------------

EnableExplicit

IncludePath #PB_Compiler_FilePath + "../Modules"
IncludeFile "SDL3.pbi"

CompilerIf #PB_Compiler_32Bit
    CompilerError "32 bits isn't supported"
CompilerEndIf

If OpenConsole() = 0 : MessageRequester("Pure_SDL3", "Failed to open console") : End : EndIf


; --- Synth state shared between main + audio threads ---------------------
; Single 8-byte writes on x64 are atomic, and only the callback writes these,
; so no lock is needed here. The main thread can READ them concurrently.
Global SampleRate.l   = 48000
Global Phase.d        = 0.0          ; oscillator phase, radians
Global LFOPhase.d     = 0.0          ; sweep LFO phase, radians
Global CurrentFreq.d  = 700.0        ; for display only (last value used)


; --- The audio callback. ProcedureC = SDLCALL/cdecl. SDL will pass:
;     userdata, *stream, additional_amount, total_amount
;   additional_amount = bytes SDL needs RIGHT NOW to keep the queue full.
ProcedureC SirenCallback(*UserData, *Stream, AdditionalAmount.l, TotalAmount.l)
    If AdditionalAmount <= 0
        ProcedureReturn
    EndIf

    ; Mono float32 = 4 bytes per sample.
    Protected SampleCount.l = AdditionalAmount / 4
    Protected *Buf = AllocateMemory(SampleCount * 4)
    If *Buf = 0
        ProcedureReturn
    EndIf

    Protected TwoPi.d         = 2.0 * #PI
    Protected SweepHz.d       = 1.0                ; LFO speed
    Protected SweepCenter.d   = 700.0              ; mid frequency
    Protected SweepAmplitude.d = 200.0             ; +/- around the center
    Protected i

    For i = 0 To SampleCount - 1
        ; LFO-modulated carrier frequency
        Protected Freq.d = SweepCenter + SweepAmplitude * Sin(LFOPhase)
        Protected Sample.f = 0.25 * Sin(Phase)
        PokeF(*Buf + i * 4, Sample)

        ; Advance phases
        Phase = Phase + TwoPi * Freq / SampleRate
        If Phase > TwoPi
            Phase = Phase - TwoPi
        EndIf
        LFOPhase = LFOPhase + TwoPi * SweepHz / SampleRate
        If LFOPhase > TwoPi
            LFOPhase = LFOPhase - TwoPi
        EndIf
        CurrentFreq = Freq
    Next

    ; Hand the freshly synthesised block to the stream.
    SDL3::PutAudioStreamData(*Stream, *Buf, SampleCount * 4)
    FreeMemory(*Buf)
EndProcedure


; --- Init SDL ------------------------------------------------------------
If Not SDL3::LoadLibrary(#PB_Compiler_FilePath + "../SDL3.dll")
    PrintN("Failed to load SDL3.dll") : Input() : End
EndIf
If Not SDL3::Init(SDL3::#SDL_INIT_AUDIO)
    PrintN("SDL_Init failed: " + SDL3::GetError()) : Input() : End
EndIf
PrintN("Audio driver: " + SDL3::GetCurrentAudioDriver())

; --- Open stream + attach callback ---------------------------------------
Define Spec.SDL3::SDL_AudioSpec
Spec\format   = SDL3::#SDL_AUDIO_F32
Spec\channels = 1
Spec\freq     = SampleRate

Define *Stream = SDL3::OpenAudioDeviceStream(SDL3::#SDL_AUDIO_DEVICE_DEFAULT_PLAYBACK, @Spec, 0, 0)
If *Stream = 0
    PrintN("OpenAudioDeviceStream failed: " + SDL3::GetError()) : Input() : End
EndIf
PrintN("Bound to: " + Chr(34) + SDL3::GetAudioDeviceName(SDL3::GetAudioStreamDevice(*Stream)) + Chr(34))

If Not SDL3::SetAudioStreamGetCallback(*Stream, @SirenCallback(), 0)
    PrintN("SetAudioStreamGetCallback failed: " + SDL3::GetError()) : Input() : End
EndIf

; OpenAudioDeviceStream opens the device PAUSED - resume it now.
If Not SDL3::ResumeAudioStreamDevice(*Stream)
    PrintN("ResumeAudioStreamDevice failed: " + SDL3::GetError())
EndIf

; --- Main thread just watches and exits after ~6 s -----------------------
PrintN("Siren playing (callback-driven)...")
Define StartTime.q = ElapsedMilliseconds()
Define LastReport.q = 0
While ElapsedMilliseconds() - StartTime < 6000
    Delay(100)
    ; Print the freq every ~500 ms so we can see it sweep.
    If ElapsedMilliseconds() - LastReport > 500
        LastReport = ElapsedMilliseconds()
        PrintN("  freq = " + StrD(CurrentFreq, 1) + " Hz")
    EndIf
Wend

PrintN("Done.")

; Detach the callback before destroying so SDL never calls a dead procedure.
SDL3::SetAudioStreamGetCallback(*Stream, 0, 0)
SDL3::DestroyAudioStream(*Stream)
SDL3::Quit()
SDL3::UnloadLibrary()
CloseConsole()
