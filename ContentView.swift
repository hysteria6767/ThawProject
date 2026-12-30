import SwiftUI

struct ContentView: View {
    @ObservedObject var engine: ThawEngine

    var body: some View {
        VStack(spacing: 20) {
            Text("ThawProject")
                .font(.title.bold())

            Text(statusText)
                .font(.subheadline)
                .foregroundColor(.secondary)

            Button(action: { engine.toggle() }) {
                Text(engine.isArmed ? buttonStopText : buttonStartText)
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
            }
            .background(surfaceBackground)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .padding()
    }

    private var surfaceBackground: some View {
        Group {
            if #available(iOS 18.0, *) {
                Color.clear.background(.ultraThinMaterial)
            } else {
                Color(UIColor.secondarySystemBackground)
            }
        }
    }

    private var isRussian: Bool {
        Locale.preferredLanguages.first?.hasPrefix("ru") ?? false
    }

    private var buttonStartText: String {
        isRussian ? "Запустить цикл" : "Start Cycle"
    }

    private var buttonStopText: String {
        isRussian ? "Остановить" : "Stop"
    }

    private var statusText: String {
        if engine.thermalState == .serious || engine.thermalState == .critical {
            return isRussian ? "Автостоп: нагрев" : "Auto-stop: thermal"
        }
        if engine.isPulsing {
            return isRussian ? "Импульс (1/мин)" : "Pulse (1/min)"
        }
        return engine.isArmed
            ? (isRussian ? "Ожидание импульса" : "Waiting for pulse")
            : (isRussian ? "Выключено" : "Idle")
    }
}
