#include "system_playback.h"

#include <flutter/standard_method_codec.h>
#include <SystemMediaTransportControlsInterop.h>
#include <winrt/Windows.Foundation.h>
#include <winrt/Windows.Media.h>

#include <algorithm>
#include <cmath>
#include <string>

namespace {
using flutter::EncodableMap;
using Value = flutter::EncodableValue;
using namespace winrt::Windows::Media;

constexpr UINT kMediaCommand = WM_APP + 0x521;
enum class Command { play, pause, stop };

template <typename T>
T Field(const EncodableMap& map, const char* name) {
  const auto it = map.find(Value(name));
  if (it != map.end()) {
    if (const auto* value = std::get_if<T>(&it->second)) return *value;
  }
  return T{};
}
}  // namespace

// Dispatch WinRT callbacks to the platform thread. Neither the window object
// nor the Flutter messenger may be captured by a system callback.
struct SystemPlayback::MediaControls {
  MediaControls(HWND window, int id) : session(id) {
    const auto interop = winrt::get_activation_factory<
        SystemMediaTransportControls, ISystemMediaTransportControlsInterop>();
    winrt::check_hresult(interop->GetForWindow(
        window, winrt::guid_of<SystemMediaTransportControls>(),
        winrt::put_abi(controls)));
    controls.IsPlayEnabled(true);
    controls.IsPauseEnabled(true);
    controls.IsStopEnabled(true);
    controls.IsEnabled(true);
    buttons = controls.ButtonPressed(
        [window, id](auto const&, SystemMediaTransportControlsButtonPressedEventArgs const& args) {
          Command command;
          switch (args.Button()) {
            case SystemMediaTransportControlsButton::Play:
              command = Command::play;
              break;
            case SystemMediaTransportControlsButton::Pause:
              command = Command::pause;
              break;
            case SystemMediaTransportControlsButton::Stop:
              command = Command::stop;
              break;
            default:
              return;
          }
          PostMessage(window, kMediaCommand, static_cast<WPARAM>(command), id);
        });
  }

  ~MediaControls() {
    try {
      controls.ButtonPressed(buttons);
      controls.PlaybackStatus(MediaPlaybackStatus::Closed);
      controls.DisplayUpdater().ClearAll();
      controls.DisplayUpdater().Update();
      controls.IsEnabled(false);
    } catch (const winrt::hresult_error&) {
      OutputDebugStringW(L"Media controls were already closed.\n");
    }
  }

  SystemMediaTransportControls controls{nullptr};
  winrt::event_token buttons{};
  int session;
  std::string title;
  std::string artist;
};

SystemPlayback::SystemPlayback(HWND window, flutter::BinaryMessenger* messenger)
    : window_(window),
      channel_(messenger, "dev.skono.sekiya/system_playback",
               &flutter::StandardMethodCodec::GetInstance()) {
  channel_.SetMethodCallHandler([this](const auto& call, auto result) {
    const auto& method = call.method_name();
    if (method == "configure") {
      Reset();
      result->Success(Value(true));
    } else if (method == "update") {
      const auto* state = std::get_if<EncodableMap>(call.arguments());
      if (state) UpdateControls(*state);
      result->Success(Value(state != nullptr));
    } else if (method == "enterPip") {
      const auto* ratio = std::get_if<double>(call.arguments());
      result->Success(Value(ratio && EnterPip(*ratio)));
    } else if (method == "exitPip") {
      result->Success(Value(ExitPip()));
    } else if (method == "dragPip" || method == "resizePip") {
      if (pip_) {
        ReleaseCapture();
        const WPARAM command = method == "dragPip" ? SC_MOVE | HTCAPTION
                                                   : SC_SIZE | WMSZ_BOTTOMRIGHT;
        PostMessage(window_, WM_SYSCOMMAND, command, 0);
      }
      result->Success();
    } else if (method == "dispose") {
      Reset();
      result->Success();
    } else {
      result->NotImplemented();
    }
  });
}

SystemPlayback::~SystemPlayback() {
  channel_.SetMethodCallHandler(nullptr);
  controls_.reset();
}

void SystemPlayback::Reset() {
  controls_.reset();
  if (pip_) ExitPip();
}

void SystemPlayback::UpdateControls(const EncodableMap& state) {
  if (!Field<bool>(state, "active") || !Field<bool>(state, "background")) {
    controls_.reset();
    return;
  }
  try {
    const int id = Field<int32_t>(state, "session");
    if (controls_ && controls_->session != id) controls_.reset();
    if (!controls_) controls_ = std::make_unique<MediaControls>(window_, id);
    auto& media = *controls_;
    const auto title = Field<std::string>(state, "title");
    const auto artist = Field<std::string>(state, "artist");
    if (media.title != title || media.artist != artist) {
      const auto updater = media.controls.DisplayUpdater();
      updater.Type(MediaPlaybackType::Music);
      updater.MusicProperties().Title(winrt::to_hstring(title));
      updater.MusicProperties().Artist(winrt::to_hstring(artist));
      updater.Update();
      media.title = title;
      media.artist = artist;
    }
    media.controls.PlaybackStatus(Field<bool>(state, "playing")
                                     ? MediaPlaybackStatus::Playing
                                     : MediaPlaybackStatus::Paused);
  } catch (const winrt::hresult_error&) {
    // Audio can still play on Windows editions without the media feature pack.
    controls_.reset();
    OutputDebugStringW(L"Windows system media controls unavailable.\n");
  }
}

bool SystemPlayback::EnterPip(double aspect) {
  if (pip_ || !std::isfinite(aspect) || aspect <= 0) return false;
  MONITORINFO monitor{};
  monitor.cbSize = sizeof(monitor);
  placement_.length = sizeof(placement_);
  if (!GetMonitorInfo(MonitorFromWindow(window_, MONITOR_DEFAULTTONEAREST), &monitor) ||
      !GetWindowPlacement(window_, &placement_) || !GetWindowRect(window_, &bounds_)) {
    return false;
  }
  const auto& work = monitor.rcWork;
  const double scale = GetDpiForWindow(window_) / 96.0;
  const int margin = static_cast<int>(20 * scale);
  ratio_ = std::clamp(aspect, 0.45, 2.35);
  const double width = std::min({384.0 * scale, (work.right - work.left) * 0.48,
                                 (work.bottom - work.top) * 0.54 * ratio_});
  const int height = static_cast<int>(std::round(width / ratio_));
  const int w = static_cast<int>(std::round(width));
  style_ = GetWindowLongPtr(window_, GWL_STYLE);
  was_topmost_ = (GetWindowLongPtr(window_, GWL_EXSTYLE) & WS_EX_TOPMOST) != 0;
  if (IsZoomed(window_)) ShowWindow(window_, SW_RESTORE);
  pip_ = true;
  SetWindowLongPtr(window_, GWL_STYLE,
                   (style_ & ~(WS_OVERLAPPEDWINDOW | WS_MAXIMIZE)) | WS_POPUP | WS_THICKFRAME);
  if (!SetWindowPos(window_, HWND_TOPMOST, work.right - margin - w,
                    work.bottom - margin - height, w, height,
                    SWP_FRAMECHANGED | SWP_NOACTIVATE | SWP_NOOWNERZORDER)) {
    ExitPip();
    return false;
  }
  return true;
}

bool SystemPlayback::ExitPip() {
  if (!pip_) return true;
  pip_ = false;
  SetWindowLongPtr(window_, GWL_STYLE, style_ & ~WS_MAXIMIZE);
  SetWindowPlacement(window_, &placement_);
  UINT flags = SWP_FRAMECHANGED | SWP_NOACTIVATE | SWP_NOOWNERZORDER;
  if (style_ & WS_OVERLAPPEDWINDOW) flags |= SWP_NOMOVE | SWP_NOSIZE;
  return SetWindowPos(window_, was_topmost_ ? HWND_TOPMOST : HWND_NOTOPMOST,
                      bounds_.left, bounds_.top, bounds_.right - bounds_.left,
                      bounds_.bottom - bounds_.top, flags) != FALSE;
}

std::optional<LRESULT> SystemPlayback::HandleMessage(UINT message, WPARAM wparam,
                                                      LPARAM lparam) {
  if (message == kMediaCommand) {
    if (controls_ && controls_->session == lparam) {
      const char* name = wparam == static_cast<WPARAM>(Command::play) ? "play" :
                         wparam == static_cast<WPARAM>(Command::pause) ? "pause" : "stop";
      channel_.InvokeMethod("command", std::make_unique<Value>(EncodableMap{
          {Value("action"), Value(name)}, {Value("session"), Value(controls_->session)}}));
    }
    return 0;
  }
  if (!pip_) return std::nullopt;
  switch (message) {
    case WM_NCCALCSIZE:
      if (wparam) return 0;
      break;
    case WM_GETMINMAXINFO: {
      auto* info = reinterpret_cast<MINMAXINFO*>(lparam);
      const LONG width = MulDiv(180, GetDpiForWindow(window_), 96);
      info->ptMinTrackSize = {width, static_cast<LONG>(width / ratio_)};
      return 0;
    }
    case WM_SIZING: {
      auto* rect = reinterpret_cast<RECT*>(lparam);
      const LONG height = static_cast<LONG>((rect->right - rect->left) / ratio_);
      if (wparam == WMSZ_TOP || wparam == WMSZ_TOPLEFT || wparam == WMSZ_TOPRIGHT) {
        rect->top = rect->bottom - height;
      } else {
        rect->bottom = rect->top + height;
      }
      return TRUE;
    }
    case WM_CLOSE:
      channel_.InvokeMethod("restore", nullptr);
      return 0;
  }
  return std::nullopt;
}
