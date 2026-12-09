import Testing

@testable import ControllingTime

@MainActor
@Suite struct ControllingTimeTests {
  @Test(arguments: 1...1_000) func countdown(_: Int) async throws {
    let model = CountdownModel(clock: ImmediateClock())
    model.startCountdownButtonTapped()
    try await Task.sleep(for: .seconds(0.1))
    #expect(model.countdown == 0)
  }
}
