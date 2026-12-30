import Foundation
import AVFoundation
import UIKit

final class ThawEngine: ObservableObject {
    @Published var isArmed = false
    @Published var isPulsing = false
    @Published var thermalState: ProcessInfo.ThermalState = ProcessInfo.processInfo.thermalState

    private var cycleTimer: Timer?
    private var pulseTasks: [Task<Void, Never>] = []
    private var audioPlayer: AVAudioPlayer?
    private var thermalObserver: NSObjectProtocol?

    init() {
        thermalObserver = NotificationCenter.default.addObserver(
            forName: ProcessInfo.thermalStateDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            guard let self else { return }
            let state = ProcessInfo.processInfo.thermalState
            self.thermalState = state
            if state == .serious || state == .critical {
                self.disarmSilently()
            }
        }
    }

    func toggle() {
        isArmed ? disarmSilently() : arm()
    }

    func arm() {
        let current = ProcessInfo.processInfo.thermalState
        thermalState = current
        guard current != .serious && current != .critical else { return }

        configureSilentAudioMix()
        isArmed = true

        // Первый импульс сразу, затем раз в 60 секунд
        triggerPulse()
        let timer = Timer(timeInterval: 60, repeats: true) { [weak self] _ in
            self?.triggerPulse()
        }
        RunLoop.main.add(timer, forMode: .common)
        cycleTimer = timer
    }

    func disarmSilently() {
        isArmed = false
        cycleTimer?.invalidate()
        cycleTimer = nil
        stopPulse()
        audioPlayer?.stop()
    }

    private func triggerPulse() {
        guard isArmed else { return }
        let state = ProcessInfo.processInfo.thermalState
        thermalState = state
        if state == .serious || state == .critical {
            disarmSilently()
            return
        }

        stopPulse()
        isPulsing = true

        let workers = max(2, ProcessInfo.processInfo.activeProcessorCount)
        for _ in 0..<workers {
            let task = Task.detached(priority: .userInitiated) {
                let deadline = Date().addingTimeInterval(6) // ~6 сек ощутимый скачок
                var acc: UInt64 = 1
                while !Task.isCancelled && Date() < deadline {
                    for i in 1..<400_000 {
                        acc = acc &* 2862933555777941757 &+ UInt64(i)
                    }
                    await Task.yield()
                }
            }
            pulseTasks.append(task)
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 6) { [weak self] in
            self?.stopPulse()
        }
    }

    private func stopPulse() {
        pulseTasks.forEach { $0.cancel() }
        pulseTasks.removeAll()
        isPulsing = false
    }

    private func configureSilentAudioMix() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, options: [.mixWithOthers])
        try? session.setActive(true)
        // Сюда подключается короткий зацикленный WAV с тишиной из bundle (silent.wav)
    }

    deinit {
        if let thermalObserver {
            NotificationCenter.default.removeObserver(thermalObserver)
        }
        disarmSilently()
    }
}
