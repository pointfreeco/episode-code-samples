import SwiftUI

@Observable
@MainActor
class CountdownModel {
  let clock: any NonsendingClock<Duration>
  var countdown = 60
  private var countdownTask: Task<Void, any Error>?

  var isCountingDown: Bool { countdownTask != nil }

  init(clock: any NonsendingClock<Duration>) {
    self.clock = clock
  }

  func startCountdownButtonTapped() {
    countdownTask = Task.immediate {
      while countdown > 0 {
        try await clock.sleep(for: .seconds(1))
        countdown -= 1
        //{ Thread.sleep(forTimeInterval: 0.0001) }()
      }
    }
  }

  func stopCountdownButtonTapped() {
    countdownTask?.cancel()
    countdownTask = nil
  }
}

struct CountdownView: View {
  let model: CountdownModel

  var body: some View {
    VStack(spacing: 16) {
      if model.countdown == 0 {
        Text("🎉")
          .font(.largeTitle)
      } else {
        Text(model.countdown, format: .number)
          .font(.largeTitle.monospacedDigit())
          .contentTransition(.numericText())
          .animation(.easeInOut, value: model.countdown)

        VStack {
          if model.isCountingDown {
            Button("Stop", action: model.stopCountdownButtonTapped)
              .transition(.opacity.combined(with: .scale))
          } else {
            Button("Start") {
              model.startCountdownButtonTapped()
            }
            .transition(.opacity.combined(with: .scale))
          }
        }
        .animation(.easeInOut, value: model.isCountingDown)
      }
    }
    .padding()
  }
}

#Preview {
  CountdownView(model: CountdownModel(clock: ContinuousClock()))
}
