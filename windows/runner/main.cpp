#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include "flutter_window.h"
#include "utils.h"

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // Single-instance guard on Windows to prevent concurrent SQLite locks
  // on sollu_pos.sqlite when launching the app twice.
  HANDLE hMutex = ::CreateMutexW(
      nullptr, TRUE, L"Local\\SolluPosAppSingleInstanceMutex");
  if (hMutex != nullptr && ::GetLastError() == ERROR_ALREADY_EXISTS) {
#if defined(FLUTTER_APP_NAME)
    std::wstring existing_title = Utf16FromUtf8(FLUTTER_APP_NAME);
#else
    std::wstring existing_title = L"Sollu POS";
#endif
    HWND existing_window = ::FindWindowW(nullptr, existing_title.c_str());
    if (existing_window != nullptr) {
      if (::IsIconic(existing_window)) {
        ::ShowWindow(existing_window, SW_RESTORE);
      }
      ::SetForegroundWindow(existing_window);
    }
    ::CloseHandle(hMutex);
    return EXIT_SUCCESS;
  }

  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  Win32Window::Point origin(10, 10);
  Win32Window::Size size(1280, 720);
#if defined(FLUTTER_APP_NAME)
  std::wstring window_title = Utf16FromUtf8(FLUTTER_APP_NAME);
#else
  std::wstring window_title = L"Sollu POS";
#endif
  if (window_title.empty()) {
    window_title = L"Sollu POS";
  }
  if (!window.Create(window_title.c_str(), origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  if (hMutex != nullptr) {
    ::CloseHandle(hMutex);
  }
  return EXIT_SUCCESS;
}
