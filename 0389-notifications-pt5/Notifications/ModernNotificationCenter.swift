import Foundation
import OrderedCollections
import Synchronization

final class ModernNotificationCenter: Sendable {
  static let `default` = ModernNotificationCenter()

  @MainActor
  private var observers: [ObjectIdentifier: OrderedDictionary<UUID, @MainActor (any MainActorMessage) -> Void>] = [:]






        struct Waiter {
          let continuation: CheckedContinuation<Delivery, Never>
          let isolation: any Actor?
        }
        struct Delivery {
          let message: any Message
          let acknowledgement: CheckedContinuation<Void, Never>
        }






  private let waiters = Mutex<[ObjectIdentifier: [Waiter]]>([:])

  @MainActor
  func post<M: MainActorMessage>(_ message: M) {
    let type = ObjectIdentifier(M.self)
    let observers = observers[type, default: [:]].values
    for observer in observers {
      observer(message)
    }
  }

  @MainActor
  func addObserver<M: MainActorMessage>(
    for type: M.Type,
    using observer: @escaping @MainActor (M) -> Void
  ) -> ObservationToken {
    let type = ObjectIdentifier(type)
    let id = UUID()
    observers[type, default: [:]][id] = { anyMainActorMessage in
      observer(anyMainActorMessage as! M)
    }
    return ObservationToken { [self] in
      observers[type]?.removeValue(forKey: id)
    }
  }

  @MainActor
  final class ObservationToken {
    private let onCancel: () -> Void
    init(onCancel: @escaping () -> Void) {
      self.onCancel = onCancel
    }
    func cancel() { onCancel() }
    isolated deinit { onCancel() }
  }

  protocol MainActorMessage {}

  func post<M: Message>(_ message: M) async {
    let waiters = waiters.withLock {
      $0.removeValue(forKey: ObjectIdentifier(M.self)) ?? []
    }
    for waiter in waiters {
      await Self.deliver(message: message, waiter: waiter, isolation: waiter.isolation)
    }
  }

  private static func deliver(
    message: some Message,
    waiter: Waiter,
    isolation: isolated any Actor?
  ) async {
    await withCheckedContinuation { continuation in
      waiter.continuation.resume(
        returning: Delivery(
          message: message,
          acknowledgement: continuation
        )
      )
    }
  }

  func messages<M: Message>(for type: M.Type) -> some AsyncSequence<M, Never> {
    Messages(center: self)
  }

  nonisolated(nonsending)
  private func next<M>(isolation actor: any Actor?) async -> M? {
    let delivery = await withCheckedContinuation { continuation in
      waiters.withLock { waiters in
        waiters[ObjectIdentifier(M.self), default: []].append(
          Waiter(
            continuation: continuation,
            isolation: actor
          )
        )
      }
    }
    defer {
      delivery.acknowledgement.resume()
    }
    return delivery.message as? M
  }

  struct Messages<M>: AsyncSequence {
    typealias Element = M
    typealias Failure = Never

    let center: ModernNotificationCenter

    func makeAsyncIterator() -> AsyncIterator {
      AsyncIterator(center: center)
    }

    struct AsyncIterator: AsyncIteratorProtocol {
      typealias Element = M
      typealias Failure = Never

      let center: ModernNotificationCenter

      func next() async -> M? {
        await next(isolation: nil)
      }

      func next(isolation actor: isolated (any Actor)?) async throws(Never) -> M? {
        await center.next(isolation: actor)
      }
    }
  }

  protocol Message: Sendable {}
}

