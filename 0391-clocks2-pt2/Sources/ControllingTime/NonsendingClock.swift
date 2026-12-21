public protocol NonsendingClock<Duration>: Clock {
  associatedtype Duration

  // Implicitly: nonisolated(nonsending)
  @_nonoverride
  func sleep(until deadline: Self.Instant, tolerance: Self.Instant.Duration?) async throws
}

extension NonsendingClock {
  // Implicitly: nonisolated(nonsending)
  public func sleep(for duration: Self.Instant.Duration, tolerance: Self.Instant.Duration? = nil) async throws {
    try await sleep(until: now.advanced(by: duration), tolerance: tolerance)
  }
}

extension ContinuousClock: NonsendingClock {}
extension SuspendingClock: NonsendingClock {}
