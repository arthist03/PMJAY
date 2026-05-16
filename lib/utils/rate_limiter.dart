import 'dart:collection';

/// Client-side rate limiter for AI search requests.
/// Prevents excessive API calls by enforcing per-minute and per-hour limits.
class RateLimiter {
  final int maxPerMinute;
  final int maxPerHour;

  final Queue<DateTime> _minuteWindow = Queue<DateTime>();
  final Queue<DateTime> _hourWindow = Queue<DateTime>();

  RateLimiter({
    this.maxPerMinute = 6,
    this.maxPerHour = 30,
  });

  /// Returns true if the request is allowed under rate limits.
  bool tryConsume() {
    final now = DateTime.now();
    _pruneWindow(_minuteWindow, const Duration(minutes: 1), now);
    _pruneWindow(_hourWindow, const Duration(hours: 1), now);

    if (_minuteWindow.length >= maxPerMinute) return false;
    if (_hourWindow.length >= maxPerHour) return false;

    _minuteWindow.add(now);
    _hourWindow.add(now);
    return true;
  }

  /// How many seconds until the next request is allowed.
  /// Returns 0 if a request is available now.
  int get secondsUntilAvailable {
    final now = DateTime.now();
    _pruneWindow(_minuteWindow, const Duration(minutes: 1), now);
    _pruneWindow(_hourWindow, const Duration(hours: 1), now);

    if (_minuteWindow.length < maxPerMinute && _hourWindow.length < maxPerHour) {
      return 0;
    }

    // Calculate when the oldest entry in the limiting window expires
    if (_minuteWindow.length >= maxPerMinute && _minuteWindow.isNotEmpty) {
      final oldest = _minuteWindow.first;
      final expiry = oldest.add(const Duration(minutes: 1));
      return expiry.difference(now).inSeconds.clamp(1, 60);
    }

    if (_hourWindow.length >= maxPerHour && _hourWindow.isNotEmpty) {
      final oldest = _hourWindow.first;
      final expiry = oldest.add(const Duration(hours: 1));
      return expiry.difference(now).inSeconds.clamp(1, 3600);
    }

    return 0;
  }

  /// Remaining requests in the current minute window.
  int get remainingInMinute {
    _pruneWindow(_minuteWindow, const Duration(minutes: 1), DateTime.now());
    return (maxPerMinute - _minuteWindow.length).clamp(0, maxPerMinute);
  }

  void _pruneWindow(Queue<DateTime> window, Duration duration, DateTime now) {
    while (window.isNotEmpty && now.difference(window.first) > duration) {
      window.removeFirst();
    }
  }
}
