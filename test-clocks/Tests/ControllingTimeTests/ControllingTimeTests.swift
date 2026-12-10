import Testing

@testable import ControllingTime

@MainActor
@Suite struct ControllingTimeTests {
  @Test(arguments: 1...1_000) func countdown(_: Int) {
    let model = CountdownModel(clock: ImmediateClock())
    model.startCountdownButtonTapped()
    #expect(model.countdown == 0)
  }

  @Test func `immediate clocks are immediate`() async throws {
    let clock = ImmediateClock<Duration>()
    var didSleep = false
    let task = Task.immediate {
      try await clock.sleep(for: .seconds(1))
      didSleep = true
    }
    #expect(didSleep)
    try await task.value
  }

  @Test func `erased immediate clocks are immediate`() async throws {
    let clock: any NonsendingClock<Duration> = ImmediateClock<Duration>()
    var didSleep = false
    let task = Task.immediate {
      try await clock.sleep(for: .seconds(1))
      didSleep = true
    }
    #expect(didSleep)
    try await task.value
  }

  @Test(arguments: 1...1000) func testClock(_: Int) async throws {
    let clock = TestClock<Duration>()
    let model = CountdownModel(clock: clock)
    model.startCountdownButtonTapped()
    await clock.advance(by: .seconds(1))
    #expect(model.countdown == 59)
  }

  @Test func `countdown 60 seconds`() async throws {
    let clock = TestClock<Duration>()
    let model = CountdownModel(clock: clock)
    model.startCountdownButtonTapped()
    for _ in 1...60 {
      await clock.advance(by: .seconds(1))
    }
    #expect(model.countdown == 0)
  }

  @Test func `advance 2 seconds`() async throws {
    let clock = TestClock<Duration>()
    let model = CountdownModel(clock: clock)
    model.startCountdownButtonTapped()
    await clock.advance(by: .seconds(2))
    #expect(model.countdown == 58)
  }

  @Test func `advance 60 seconds`() async throws {
    let clock = TestClock<Duration>()
    let model = CountdownModel(clock: clock)
    model.startCountdownButtonTapped()
    await clock.advance(by: .seconds(60))
    #expect(model.countdown == 0)
    try /*await*/ clock.checkSleeps()
  }

  @concurrent
  @Test func run() async throws {
    let clock = TestClock<Duration>()
    let model = await CountdownModel(clock: clock)
    await model.startCountdownButtonTapped()
    await clock.run(/*timeout: .seconds(1)*/)
    #expect(await model.countdown == 0)
  }

  @Test(arguments: 1...1_000)
  @concurrent func `advance 2 seconds from a different isolation domain`(_: Int) async throws {
    let clock = TestClock<Duration>()
    let model = await CountdownModel(clock: clock)
    await model.startCountdownButtonTapped()
    await clock.advance(by: .seconds(60))
    let countdown = await model.countdown
    #expect(countdown == 0)
  }

  @Test func stop() async throws {
    let clock = TestClock<Duration>()
    let model = CountdownModel(clock: clock)
    model.startCountdownButtonTapped()
    await clock.advance(by: .seconds(2))
    #expect(model.countdown == 58)
    model.stopCountdownButtonTapped()
    #expect(model.countdown == 58)
    try clock.checkSleeps()
  }

  @Test func `cancellation race`() async throws {
    let clock = TestClock<Duration>()
    let task = Task {
      try await clock.sleep(for: .seconds(1))
    }
    await Task { @concurrent in
      task.cancel()
    }
    .value
    await #expect(throws: CancellationError.self) {
      try await task.value
    }
  }

  @Test @concurrent func `sleep in non-isolated context`() async throws {
    let clock = TestClock<Duration>()
    try await clock.sleep(for: .seconds(1))
  }
}
