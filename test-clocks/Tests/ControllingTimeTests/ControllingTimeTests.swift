import Clocks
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

  @Test func testClock() async throws {
    let clock = TestClock()
    let model = CountdownModel(clock: clock)
    model.startCountdownButtonTapped()
    await clock.advance(by: .seconds(1))
    #expect(model.countdown == 59)
    await clock.advance(by: .seconds(1))
    #expect(model.countdown == 58)
    await clock.advance(by: .seconds(58))
    #expect(model.countdown == 0)
  }

  @Suite struct NonMainActorTests {
    @Test(arguments: 1...1_000) func testClock(_: Int) async throws {
      let clock = TestClock()
      let model = await CountdownModel(clock: clock)
      await model.startCountdownButtonTapped()
      await clock.advance(by: .seconds(1))
      #expect(await model.countdown == 59)
      await clock.advance(by: .seconds(1))
      #expect(await model.countdown == 58)
      await clock.advance(by: .seconds(58))
      #expect(await model.countdown == 0)
    }
  }
}
