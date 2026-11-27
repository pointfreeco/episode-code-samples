import Testing

@testable import Notifications

struct ModernNotificationsTests {
  @MainActor @Test func mainActor() {
    let model = Model()
    model.mainActorIncrementButtonTapped()
    #expect(model.count == 1)
  }

  @MainActor @Test func modernMessage() async {
    let model = Model()
    await model.modernIncrementButtonTapped()
    #expect(model.count == 1)
  }


  @MainActor @Test func `observers are notified in order`() {
    let center = ModernNotificationCenter()
    var values: [Int] = []
    let tokens = (1...10).map { index in
      center.addObserver(for: MainActorIncrementMessage.self) { _ in
        values.append(index)
      }
    }
    center.post(MainActorIncrementMessage())
    #expect(values == Array(1...10))
    _ = tokens
  }

  @concurrent @Test func `post from background`() async {
    let model = await Model()
    let limit = 100_000
    for _ in 1...limit {
      await ModernNotificationCenter.default.post(IncrementMessage())
    }
    let count = await model.count
    #expect(count == limit)
  }
}

