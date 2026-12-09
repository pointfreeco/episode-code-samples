import Testing

@testable import ControllingTime

@MainActor
@Suite struct ControllingTimeTests {
  @Test func countdown() async throws {
    let model = CountdownModel()
    model.startCountdownButtonTapped()
    try await Task.sleep(for: .seconds(63))
    #expect(model.countdown == 0)
  }
}
