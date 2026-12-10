import SwiftUI
import UIKit
import AudioToolbox
import Combine

struct UnlockView: View {
    let request: UnlockRequest
    @EnvironmentObject private var state: AppState
    @Environment(\.dismiss) private var dismiss

    private enum Stage { case intro, breathing, pushups, done }
    @State private var stage: Stage = .intro
    @State private var minutes = 10

    private var group: LockGroup? { state.lockGroup(forTarget: request.target) }
    private var title: String { state.title(forTarget: request.target) }
    private var exercise: ExerciseKind { group?.exercise ?? .choice }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            switch stage {
            case .intro:
                intro
            case .breathing:
                BreathingView(cycles: group?.breathCycles ?? 3) { finishExercise() }
            case .pushups:
                PushupView(target: group?.pushups ?? 10) { finishExercise() }
            case .done:
                done
            }
        }
        .foregroundStyle(.white)
        .preferredColorScheme(.dark)
        .animation(.easeInOut(duration: 0.35), value: stage)
        .onAppear {
            minutes = group?.unlockMinutes ?? 10
            UIApplication.shared.isIdleTimerDisabled = true
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
        }
    }

    // MARK: Écran 1 — choix

    private var intro: some View {
        VStack(spacing: 22) {
            Spacer()
            Text("Déverrouiller")
                .font(.system(size: 32, design: .serif))
                .italic()
            Text(title)
                .font(.system(size: 40, weight: .bold))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.6)
            Text("Aujourd'hui : \(state.todayStat.unlocks) déverrouillage(s) · objectif \(state.data.dailyGoal) max")
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.55))
                .multilineTextAlignment(.center)
            Spacer()

            HStack(spacing: 14) {
                if exercise != .pushups {
                    ExerciseCard(
                        title: "Respiration",
                        subtitle: "\(group?.breathCycles ?? 3) respirations lentes",
                        symbol: "wind"
                    ) { stage = .breathing }
                }
                if exercise != .breathing {
                    ExerciseCard(
                        title: "Pompes",
                        subtitle: "\(group?.pushups ?? 10) pompes",
                        symbol: "figure.strengthtraining.functional"
                    ) { stage = .pushups }
                }
            }

            Button {
                state.recordAvoided()
                dismiss()
            } label: {
                Text("Je n'en ai pas besoin")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(.white, in: RoundedRectangle(cornerRadius: 16))
                    .foregroundStyle(.black)
            }
            .padding(.top, 6)
        }
        .padding(24)
    }

    // MARK: Écran 3 — accès

    private var done: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "checkmark.circle")
                .font(.system(size: 64, weight: .thin))
            Text("Bien joué.")
                .font(.system(size: 34, design: .serif))
                .italic()
            Text("Accès pendant combien de temps ?")
                .foregroundStyle(.white.opacity(0.7))
            Picker("Durée", selection: $minutes) {
                ForEach(durationOptions, id: \.self) { m in
                    Text("\(m) min").tag(m)
                }
            }
            .pickerStyle(.segmented)
            Spacer()

            ScrollView {
                VStack(spacing: 10) {
                    ForEach(state.apps(forTarget: request.target)) { app in
                        Button { open(app) } label: {
                            Text("Ouvrir \(app.name)")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(.white, in: RoundedRectangle(cornerRadius: 16))
                                .foregroundStyle(.black)
                        }
                    }
                }
            }
            .frame(maxHeight: 230)
            .scrollBounceBehavior(.basedOnSize)

            Button("Finalement, non merci") {
                state.recordAvoided()
                dismiss()
            }
            .foregroundStyle(.white.opacity(0.7))
        }
        .padding(24)
    }

    private var durationOptions: [Int] {
        Array(Set([5, 10, 15, 30, group?.unlockMinutes ?? 10])).sorted()
    }

    private func finishExercise() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        stage = .done
    }

    private func open(_ app: AppLink) {
        let appState = state
        appState.completeUnlock(target: request.target, minutes: minutes)
        dismiss()
        Task {
            try? await Task.sleep(for: .milliseconds(350))
            appState.openURL(app)
        }
    }
}

struct ExerciseCard: View {
    let title: String
    let subtitle: String
    let symbol: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 14) {
                Image(systemName: symbol)
                    .font(.system(size: 44, weight: .ultraLight))
                    .frame(height: 60)
                Text(title).font(.headline)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.6))
                    .multilineTextAlignment(.center)
            }
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: 190)
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(.white.opacity(0.85), lineWidth: 1.5))
            .contentShape(RoundedRectangle(cornerRadius: 20))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Respiration

struct BreathingView: View {
    let cycles: Int
    var onComplete: () -> Void

    @State private var expanded = false
    @State private var phase = "Installe-toi"
    @State private var cycle = 0

    var body: some View {
        VStack(spacing: 44) {
            Spacer()
            ZStack {
                ForEach(0..<6, id: \.self) { i in
                    Circle()
                        .fill(Color.white.opacity(0.28))
                        .frame(width: 130, height: 130)
                        .offset(x: expanded ? 62 : 0)
                        .rotationEffect(.degrees(Double(i) * 60))
                        .blendMode(.plusLighter)
                }
            }
            .compositingGroup()
            .frame(width: 300, height: 300)
            .rotationEffect(.degrees(expanded ? 60 : 0))
            .scaleEffect(expanded ? 1 : 0.4)

            Text(phase)
                .font(.system(size: 26, design: .serif))
                .italic()
                .contentTransition(.opacity)
            Text("\(min(cycle + 1, cycles)) / \(cycles)")
                .font(.footnote.monospacedDigit())
                .foregroundStyle(.white.opacity(0.5))
            Spacer()
        }
        .task { await run() }
    }

    private func run() async {
        try? await Task.sleep(for: .seconds(1.5))
        for c in 0..<cycles {
            if Task.isCancelled { return }
            cycle = c
            UIImpactFeedbackGenerator(style: .soft).impactOccurred()
            phase = "Inspire"
            withAnimation(.easeInOut(duration: 4)) { expanded = true }
            try? await Task.sleep(for: .seconds(4))
            phase = "Retiens"
            try? await Task.sleep(for: .seconds(2))
            UIImpactFeedbackGenerator(style: .soft).impactOccurred()
            phase = "Expire"
            withAnimation(.easeInOut(duration: 6)) { expanded = false }
            try? await Task.sleep(for: .seconds(6))
        }
        if Task.isCancelled { return }
        onComplete()
    }
}

// MARK: - Pompes (capteur de proximité, sans caméra)

struct PushupView: View {
    let target: Int
    var onComplete: () -> Void

    @State private var count = 0
    @State private var isNear = false
    @State private var sensorAvailable = true
    @State private var manual = false
    @State private var finished = false

    private var progress: Double { target > 0 ? min(Double(count) / Double(target), 1) : 1 }

    var body: some View {
        VStack(spacing: 28) {
            Spacer()
            Text("Pompes")
                .font(.system(size: 30, design: .serif))
                .italic()
            Text(manual
                 ? "Touche l'écran avec ton nez à chaque pompe."
                 : "Pose le téléphone au sol sous ton visage, écran vers le haut. À chaque pompe, approche ton visage du haut de l'écran.")
                .font(.callout)
                .foregroundStyle(.white.opacity(0.65))
                .multilineTextAlignment(.center)

            ZStack {
                Circle().stroke(Color.white.opacity(0.15), lineWidth: 10)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(Color.white, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.easeOut, value: count)
                VStack(spacing: 2) {
                    Text("\(count)")
                        .font(.system(size: 76, weight: .bold, design: .rounded))
                        .contentTransition(.numericText())
                    Text("sur \(target)")
                        .foregroundStyle(.white.opacity(0.6))
                }
            }
            .frame(width: 230, height: 230)

            if !manual {
                Button(sensorAvailable ? "Le capteur ne réagit pas ? Mode toucher" : "Capteur indisponible : passer en mode toucher") {
                    switchToManual()
                }
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.7))
            }
            Spacer()
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture {
            if manual { increment() }
        }
        .onAppear { startSensor() }
        .onDisappear { stopSensor() }
        .onReceive(NotificationCenter.default.publisher(for: UIDevice.proximityStateDidChangeNotification)) { _ in
            guard !manual else { return }
            let near = UIDevice.current.proximityState
            if isNear && !near { increment() }
            isNear = near
        }
    }

    private func startSensor() {
        UIDevice.current.isProximityMonitoringEnabled = true
        sensorAvailable = UIDevice.current.isProximityMonitoringEnabled
        if !sensorAvailable { manual = true }
    }

    private func stopSensor() {
        UIDevice.current.isProximityMonitoringEnabled = false
    }

    private func switchToManual() {
        stopSensor()
        manual = true
    }

    private func increment() {
        guard !finished else { return }
        count += 1
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        AudioServicesPlaySystemSound(1104)
        if count >= target {
            finished = true
            stopSensor()
            Task {
                try? await Task.sleep(for: .milliseconds(600))
                onComplete()
            }
        }
    }
}
