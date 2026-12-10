import Synchronization

final class TestClock<Duration: DurationProtocol & Hashable>: NonsendingClock {
  private let state = Mutex(State())

  private struct State {
    var now = Instant()
    var sleeps: [Sleep] = []
  }
  private struct Sleep {
    let deadline: Instant
    let continuation: CheckedContinuation<Acknowledgement, Never>
  }
  private struct Acknowledgement {
    let continuation: CheckedContinuation<Void, Never>
  }

  var now: Instant {
    state.withLock(\.now)
  }

  var minimumResolution: Duration { .zero }

  func sleep(until deadline: Instant, tolerance: Duration?) async throws {
    let acknowledgement = await withCheckedContinuation { continuation in
      state.withLock {
        $0.sleeps.append(
          Sleep(deadline: deadline, continuation: continuation)
        )
      }
    }
    acknowledgement.continuation.resume()
  }

  func advance(by duration: Duration) async {
    await advance(to: now.advanced(by: duration))
  }

  func advance(to deadline: Instant) async {
    let sleeps = state.withLock { state in
      state.now = deadline
      let sleeps = state.sleeps.filter { $0.deadline <= state.now }
      state.sleeps.removeAll { $0.deadline <= state.now }
      return sleeps
    }
    for sleep in sleeps {
      await withCheckedContinuation { continuation in
        sleep.continuation.resume(
          returning: Acknowledgement(
            continuation: continuation
          )
        )
      }
    }
  }

  struct Instant: InstantProtocol {
    fileprivate let offset: Duration

    init(offset: Duration = .zero) {
      self.offset = offset
    }

    func advanced(by duration: Duration) -> TestClock<Duration>.Instant {
      .init(offset: self.offset + duration)
    }

    func duration(to other: TestClock<Duration>.Instant) -> Duration {
      other.offset - self.offset
    }

    static func < (lhs: borrowing TestClock<Duration>.Instant, rhs: borrowing TestClock<Duration>.Instant) -> Bool {
      lhs.offset < rhs.offset
    }
  }
}
