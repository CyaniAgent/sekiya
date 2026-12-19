#ifndef RUNNER_SYSTEM_PLAYBACK_H_
#define RUNNER_SYSTEM_PLAYBACK_H_

#include <flutter/encodable_value.h>
#include <flutter/method_channel.h>
#include <windows.h>

#include <memory>
#include <optional>

class SystemPlayback {
 public:
  SystemPlayback(HWND window, flutter::BinaryMessenger* messenger);
  ~SystemPlayback();
  std::optional<LRESULT> HandleMessage(UINT message, WPARAM wparam, LPARAM lparam);

 private:
  struct MediaControls;
  void UpdateControls(const flutter::EncodableMap& state);
  void Reset();
  bool EnterPip(double ratio);
  bool ExitPip();

  HWND window_;
  flutter::MethodChannel<flutter::EncodableValue> channel_;
  std::unique_ptr<MediaControls> controls_;
  bool pip_ = false;
  bool was_topmost_ = false;
  LONG_PTR style_ = 0;
  RECT bounds_{};
  WINDOWPLACEMENT placement_{};
  double ratio_ = 1.0;
};

#endif  // RUNNER_SYSTEM_PLAYBACK_H_
