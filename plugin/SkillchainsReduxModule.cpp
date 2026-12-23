// SkillchainsReduxModule.cpp - the whole native side of SkillchainsRedux.
//
// Everything else (the hook, the renderer, the shared texture cache, the Lua API) comes from nui,
// vendored unchanged in plugin/nui. Build with build.sh or build.bat; the result is
// libs/_skillchainsredux.dll, one self-contained 32-bit DLL.
#include <windows.h>

#include "host.hpp"

namespace {
// The DLL keeps its own version number: rebuild only when plugin/ changes.
nui::HostConfig const kConfig {"skillchainsrdx", "0.1"};  // the name on nui's shared hook: 15 characters at most
}  // namespace

BOOL WINAPI DllMain(HINSTANCE, DWORD reason, LPVOID) {
    if (reason == DLL_PROCESS_DETACH) nui::host_detach();
    return TRUE;
}

extern "C" __declspec(dllexport) int __cdecl luaopen__skillchainsredux(lua_State* L) {
    return nui::host_open(L, kConfig);
}
