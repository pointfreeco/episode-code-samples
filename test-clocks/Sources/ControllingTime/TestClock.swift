import Foundation
import IssueReporting
import Synchronization

final class TestClock<Duration: DurationProtocol & Hashable>: NonsendingClock {
  private let state = Mutex(State())

  private struct State {
    var now = Instant()
    var sleeps: [Sleep] = []
  }
  private struct Sleep {
    let id: UUID
    let deadline: Instant
    let continuation: CheckedContinuation<Acknowledgement, any Error>
    let isolation: any Actor
  }
  private struct Acknowledgement {
    let continuation: CheckedContinuation<Void, Never>
  }

  var now: Instant {
    state.withLock(\.now)
  }

//  import Clocks

  var minimumResolution: Duration { .zero }

  func sleep(until deadline: Instant, tolerance: Duration?) async throws {
    guard let isolation = #isolation as any Actor?
    else {
      reportIssue("Cannot sleep from non-isolated contexts")
      return
    }
    try Task.checkCancellation()
    let id = UUID()
    let acknowledgement = try await withTaskCancellationHandler {
      try await withCheckedThrowingContinuation { continuation in
        let isCancelled = state.withLock {
          guard !Task.isCancelled else {
            return true
          }
          $0.sleeps.append(
            Sleep(
              id: id,
              deadline: deadline,
              continuation: continuation,
              isolation: isolation
            )
          )
          return false
        }
        if isCancelled {
          continuation.resume(throwing: CancellationError())
        }
      }
    } onCancel: {
      let sleep = state.withLock { state -> Sleep? in
        guard let index = state.sleeps.firstIndex(where: { $0.id == id })
        else {
          return nil
        }
        return state.sleeps.remove(at: index)
      }
      sleep?.continuation.resume(throwing: CancellationError())
    }
    acknowledgement.continuation.resume()
  }

  func advance(by duration: Duration) async {
    await advance(to: now.advanced(by: duration))
  }

  func advance(to deadline: Instant) async {
    while true {
      let sleep = state.withLock { state -> Sleep? in
        state.sleeps.sort { $0.deadline < $1.deadline }
        guard
          let sleep = state.sleeps.first,
          sleep.deadline <= deadline
        else {
          state.now = deadline
          return nil
        }
        state.now = sleep.deadline
        state.sleeps.removeFirst()
        return sleep
      }
      guard let sleep else { return }
      // @MainActor: []
      await Self.wakeUp(sleep: sleep, isolation: sleep.isolation)
    }
  }

  private static func wakeUp(sleep: Sleep, isolation: isolated any Actor) async {
    // MainActor
    await withCheckedContinuation { continuation in
      sleep.continuation.resume(
        returning: Acknowledgement(
          continuation: continuation
        )
      )
    }
  }

  func run() async {
    while let deadline = state.withLock({ $0.sleeps.map(\.deadline).min() }) {
      await advance(to: deadline)
    }
  }

  struct SleepsError: Error {}
  func checkSleeps() throws {
    guard state.withLock(\.sleeps.isEmpty)
    else {
      throw SleepsError()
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

    static func < (
      lhs: borrowing TestClock<Duration>.Instant,
      rhs: borrowing TestClock<Duration>.Instant
    ) -> Bool {
      lhs.offset < rhs.offset
    }
  }
}
