/**
 * @file src/platform/macos/clipboard_macos.mm
 * @brief Native macOS NSPasteboard helpers for bidirectional clipboard sync.
 */
// standard includes
#include <atomic>
#include <cstdint>
#include <optional>
#include <string>
#include <string_view>

// platform includes
#import <AppKit/AppKit.h>
#import <Foundation/Foundation.h>

// local includes
#include "src/platform/common.h"

namespace platf::clipboard {

  namespace {
    std::atomic<std::int64_t> g_last_written_change_count {-1};
  }

  std::int64_t change_count() {
    @autoreleasepool {
      return static_cast<std::int64_t>([[NSPasteboard generalPasteboard] changeCount]);
    }
  }

  bool is_echo_change(std::int64_t current_count) {
    return current_count >= 0 && current_count == g_last_written_change_count.load(std::memory_order_relaxed);
  }

  std::optional<std::string> read_text() {
    @autoreleasepool {
      NSPasteboard *pb = [NSPasteboard generalPasteboard];
      NSString *str = [pb stringForType:NSPasteboardTypeString];
      if (!str) {
        return std::nullopt;
      }
      const char *utf8 = [str UTF8String];
      if (!utf8) {
        return std::nullopt;
      }
      return std::string(utf8);
    }
  }

  bool write_text(std::string_view text) {
    @autoreleasepool {
      NSString *str = [[NSString alloc] initWithBytes:text.data()
                                               length:text.size()
                                             encoding:NSUTF8StringEncoding];
      if (!str) {
        return false;
      }
      NSPasteboard *pb = [NSPasteboard generalPasteboard];
      [pb clearContents];
      const BOOL ok = [pb setString:str forType:NSPasteboardTypeString];
      if (ok) {
        g_last_written_change_count.store(static_cast<std::int64_t>([pb changeCount]), std::memory_order_relaxed);
      }
      return ok == YES;
    }
  }

}  // namespace platf::clipboard
