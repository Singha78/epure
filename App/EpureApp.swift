import SwiftUI

@main
struct EpureApp: App {
    @StateObject private var state = AppState.shared
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(state)
                .onOpenURL { url in state.handle(url: url) }
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active { state.becameActive() }
                }
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var state: AppState

    var body: some View {
        Group {
            if state.data.onboardingDone {
                TabView {
                    Tab("Accueil", systemImage: "square.grid.2x2") {
                        LauncherView()
                    }
                    Tab("Distractions", systemImage: "lock") {
                        DistractionsView()
                    }
                    Tab("Profil", systemImage: "person.crop.circle") {
                        ProfileView()
                    }
                }
                .tint(.white)
            } else {
                OnboardingView()
            }
        }
        .preferredColorScheme(.dark)
        .fullScreenCover(item: $state.unlockRequest) { request in
            UnlockView(request: request)
                .environmentObject(state)
        }
        .alert("Oups", isPresented: errorBinding) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(state.errorMessage ?? "")
        }
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { state.errorMessage != nil },
            set: { if !$0 { state.errorMessage = nil } }
        )
    }
}
