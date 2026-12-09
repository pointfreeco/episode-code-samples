import Synchronization

final class ImmediateClock<Duration: DurationProtocol & Hashable>: NonsendingClock {
  private let _now: Mutex<Instant>
  var now: Instant {
    _now.withLock(\.self)
  }

  var minimumResolution: Duration { .zero }

  init() {
    self._now = Mutex(Instant())
  }

  func sleep(until deadline: Instant, tolerance: Duration?) async throws {
    try Task.checkCancellation()
    _now.withLock { $0 = deadline }
  }

  // Implicitly: nonisolated(nonsending)
  func sleep(for duration: Instant.Duration, tolerance: Instant.Duration? = nil) async throws {
    try await sleep(until: now.advanced(by: duration), tolerance: tolerance)
  }

  struct Instant: InstantProtocol {
    fileprivate let offset: Duration

    init(offset: Duration = .zero) {
      self.offset = offset
    }

    func advanced(by duration: Duration) -> ImmediateClock<Duration>.Instant {
      .init(offset: self.offset + duration)
    }
    
    func duration(to other: ImmediateClock<Duration>.Instant) -> Duration {
      other.offset - self.offset
    }
    
    static func < (lhs: borrowing ImmediateClock<Duration>.Instant, rhs: borrowing ImmediateClock<Duration>.Instant) -> Bool {
      lhs.offset < rhs.offset
    }
  }
}
