; ---------------------------------------------------------------------------
;   Smoke test #7 - Events API (Phase A: type-level access).
;   No window yet (Video isn't wrapped), so we exercise the API via:
;     - RegisterEvents to allocate a user-event type
;     - PushEvent / PollEvent roundtrip of a user event
;     - PeepEvents with PEEK/GET semantics
;     - HasEvent / FlushEvent
;     - Event watch and filter callbacks
;     - SetEventEnabled / EventEnabled
;     - GetEventDescription
; ---------------------------------------------------------------------------

IncludePath #PB_Compiler_FilePath + "../Modules"
IncludeFile "SDL3.pbi"

CompilerIf #PB_Compiler_32Bit
    CompilerError "32 bits isn't supported"
CompilerEndIf

; --- Event watch / filter callbacks ---------------------------------------
; SDL_EventFilter: bool (*)(void *userdata, SDL_Event *event)
Global WatchCount = 0
Global WatchLastType.l
Global WatchLastUserData.i

ProcedureC.b OnEventWatch(*UserData, *Event.SDL3::SDL_Event)
    WatchCount + 1
    WatchLastType     = *Event\type
    WatchLastUserData = *UserData
    ProcedureReturn #True   ; watch return value is ignored
EndProcedure

Global FilterCallCount = 0
Global FilterReject = 0  ; if non-zero, filter rejects every event

ProcedureC.b OnEventFilter(*UserData, *Event.SDL3::SDL_Event)
    FilterCallCount + 1
    If FilterReject
        ProcedureReturn #False  ; reject - event is dropped
    EndIf
    ProcedureReturn #True       ; accept
EndProcedure


If OpenConsole()

    If Not SDL3::LoadLibrary(#PB_Compiler_FilePath + "../SDL3.dll")
        PrintN("Failed to load SDL3.dll")
        Input()
        End
    EndIf

    SDL3::Init(SDL3::#SDL_INIT_EVENTS)

    PrintN("--- Struct layout sanity ---")
    PrintN("SizeOf(SDL_Event):     " + Str(SizeOf(SDL3::SDL_Event)) + " (expect 128)")
    PrintN("SizeOf(SDL_CommonEvent): " + Str(SizeOf(SDL3::SDL_CommonEvent)) + " (expect 16)")
    PrintN("SizeOf(SDL_UserEvent): " + Str(SizeOf(SDL3::SDL_UserEvent)) + " (expect 40)")

    PrintN("")
    PrintN("--- RegisterEvents + Push + Poll roundtrip ---")
    Define UserTypeBase.l = SDL3::RegisterEvents(2)
    PrintN("RegisterEvents(2):     " + Str(UserTypeBase) + " (expect non-zero, >= " + Str(SDL3::#SDL_EVENT_USER) + ")")

    ; Build a user event and push it.
    Define EvOut.SDL3::SDL_Event
    EvOut\user\type      = UserTypeBase
    EvOut\user\code      = 1234
    EvOut\user\data1     = $DEADBEEF
    EvOut\user\data2     = $C0FFEE
    Define Pushed = SDL3::PushEvent(@EvOut)
    PrintN("PushEvent:             " + Str(Pushed) + " (expect 1)")

    ; Pull it back.
    Define EvIn.SDL3::SDL_Event
    Define Got = SDL3::PollEvent(@EvIn)
    PrintN("PollEvent:             " + Str(Got) + " (expect 1)")
    PrintN("  type:                " + Str(EvIn\type) + " (expect " + Str(UserTypeBase) + ")")
    PrintN("  user\code:           " + Str(EvIn\user\code) + " (expect 1234)")
    PrintN("  user\data1:          " + Hex(EvIn\user\data1) + " (expect DEADBEEF)")
    PrintN("  user\data2:          " + Hex(EvIn\user\data2) + " (expect C0FFEE)")
    PrintN("  timestamp non-zero:  " + Str(Bool(EvIn\common\timestamp <> 0)) + " (expect 1 - SDL stamps it)")

    PrintN("")
    PrintN("--- HasEvent / FlushEvent ---")
    EvOut\user\type = UserTypeBase
    EvOut\user\code = 1
    SDL3::PushEvent(@EvOut)
    SDL3::PushEvent(@EvOut)
    PrintN("HasEvent(UserType):    " + Str(SDL3::HasEvent(UserTypeBase)) + " (expect 1)")
    SDL3::FlushEvent(UserTypeBase)
    PrintN("After FlushEvent:      " + Str(SDL3::HasEvent(UserTypeBase)) + " (expect 0)")

    PrintN("")
    PrintN("--- PeepEvents PEEK vs GET ---")
    EvOut\user\type = UserTypeBase
    EvOut\user\code = 42
    SDL3::PushEvent(@EvOut)

    Define EvPeek.SDL3::SDL_Event
    Define PeekCount = SDL3::PeepEvents(@EvPeek, 1, SDL3::#SDL_PEEKEVENT, UserTypeBase, UserTypeBase)
    PrintN("PEEKEVENT:             count=" + Str(PeekCount) + " code=" + Str(EvPeek\user\code) + " (expect count=1 code=42)")
    PrintN("HasEvent after peek:   " + Str(SDL3::HasEvent(UserTypeBase)) + " (expect 1 - PEEK doesn't consume)")

    Define EvGet.SDL3::SDL_Event
    Define GetCount = SDL3::PeepEvents(@EvGet, 1, SDL3::#SDL_GETEVENT, UserTypeBase, UserTypeBase)
    PrintN("GETEVENT:              count=" + Str(GetCount) + " code=" + Str(EvGet\user\code) + " (expect count=1 code=42)")
    PrintN("HasEvent after get:    " + Str(SDL3::HasEvent(UserTypeBase)) + " (expect 0 - GET consumes)")

    PrintN("")
    PrintN("--- Event watch ---")
    Define WatchUserData = $A5A5A5
    SDL3::AddEventWatch(@OnEventWatch(), WatchUserData)
    WatchCount = 0
    EvOut\user\type = UserTypeBase
    SDL3::PushEvent(@EvOut)
    PrintN("Watch fired:           " + Str(WatchCount) + " (expect 1)")
    PrintN("  type seen:           " + Str(WatchLastType) + " (expect " + Str(UserTypeBase) + ")")
    PrintN("  userdata:            " + Hex(WatchLastUserData) + " (expect " + Hex(WatchUserData) + ")")
    SDL3::RemoveEventWatch(@OnEventWatch(), WatchUserData)
    SDL3::FlushEvents(UserTypeBase, UserTypeBase)

    WatchCount = 0
    SDL3::PushEvent(@EvOut)
    PrintN("After remove + push:   " + Str(WatchCount) + " (expect 0)")
    SDL3::FlushEvents(UserTypeBase, UserTypeBase)

    PrintN("")
    PrintN("--- Event filter (rejects events at queue time) ---")
    SDL3::SetEventFilter(@OnEventFilter(), 0)

    ; Verify GetEventFilter roundtrip
    Define *FilterOut, FilterUDOut.i
    Define HasFilter = SDL3::GetEventFilter(@*FilterOut, @FilterUDOut)
    PrintN("GetEventFilter:        " + Str(HasFilter) + " (expect 1)")
    PrintN("  filter ptr matches:  " + Str(Bool(*FilterOut = @OnEventFilter())) + " (expect 1)")

    ; Push - filter allows
    FilterReject = 0
    FilterCallCount = 0
    SDL3::PushEvent(@EvOut)
    PrintN("Filter accepts: filter fired=" + Str(FilterCallCount) + ", HasEvent=" + Str(SDL3::HasEvent(UserTypeBase)) + " (expect 1 / 1)")
    SDL3::FlushEvents(UserTypeBase, UserTypeBase)

    ; Push - filter rejects
    FilterReject = 1
    FilterCallCount = 0
    SDL3::PushEvent(@EvOut)
    PrintN("Filter rejects: filter fired=" + Str(FilterCallCount) + ", HasEvent=" + Str(SDL3::HasEvent(UserTypeBase)) + " (expect 1 / 0)")

    SDL3::SetEventFilter(0, 0)   ; remove filter

    PrintN("")
    PrintN("--- SetEventEnabled ---")
    PrintN("MOUSE_MOTION enabled?: " + Str(SDL3::EventEnabled(SDL3::#SDL_EVENT_MOUSE_MOTION)) + " (expect 1)")
    SDL3::SetEventEnabled(SDL3::#SDL_EVENT_MOUSE_MOTION, #False)
    PrintN("After disable:         " + Str(SDL3::EventEnabled(SDL3::#SDL_EVENT_MOUSE_MOTION)) + " (expect 0)")
    SDL3::SetEventEnabled(SDL3::#SDL_EVENT_MOUSE_MOTION, #True)
    PrintN("After re-enable:       " + Str(SDL3::EventEnabled(SDL3::#SDL_EVENT_MOUSE_MOTION)) + " (expect 1)")

    PrintN("")
    PrintN("--- GetEventDescription ---")
    EvOut\user\type = SDL3::#SDL_EVENT_QUIT
    EvOut\common\timestamp = 0
    PrintN("QUIT description:      " + SDL3::GetEventDescription(@EvOut))

    EvOut\user\type = UserTypeBase
    EvOut\user\code = 7
    PrintN("User-event desc:       " + SDL3::GetEventDescription(@EvOut))

    SDL3::Quit()
    SDL3::UnloadLibrary()

    PrintN("")
    PrintN("Press Enter to exit.")
    Input()
    CloseConsole()
EndIf
