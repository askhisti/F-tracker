import SwiftUI
import Combine

// MARK: - TOAST MANAGER

final class ToastManager: ObservableObject {
    @Published var message: String? = nil
    func show(_ msg: String) {
        withAnimation { self.message = msg }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            withAnimation { self.message = nil }
        }
    }
}

// MARK: - APP ENTRY POINT

@main
struct FitnessApp: App {
    @StateObject private var workoutStore = WorkoutStore()
    @StateObject private var activityStore = ActivityStore()
    @StateObject private var planStore = PlanStore()
    @StateObject private var stepService = HealthKitStepService()
    @StateObject private var protectionStore = ProtectionStore()
    @StateObject private var toastManager = ToastManager()
    @StateObject private var customExerciseStore = CustomExerciseStore()
    @StateObject private var bodyWeightStore = BodyWeightStore()

    var body: some Scene {
        WindowGroup {
            ZStack {
                ContentView()
                    .environmentObject(workoutStore)
                    .environmentObject(activityStore)
                    .environmentObject(planStore)
                    .environmentObject(stepService)
                    .environmentObject(protectionStore)
                    .environmentObject(toastManager)
                    .environmentObject(customExerciseStore)
                    .environmentObject(bodyWeightStore)
                    .onAppear {
                        workoutStore.load()
                        activityStore.load()
                        planStore.load()
                        protectionStore.load()
                        customExerciseStore.load()
                        bodyWeightStore.load()
                        Task {
                            await stepService.requestAuthorization()
                            await stepService.refreshTodaySteps()
                        }
                    }

                if let message = toastManager.message {
                    VStack {
                        Spacer()
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(DesignTokens.Status.success)
                            Text(message)
                                .font(.subheadline.bold())
                                .foregroundStyle(.primary)
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                        .background(.regularMaterial, in: Capsule())
                        .shadow(color: .black.opacity(0.12), radius: 12, y: 4)
                        .padding(.bottom, 80)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                    .zIndex(100)
                }
            }
        }
    }
}

// MARK: - ROOT VIEW

struct ContentView: View {
    @EnvironmentObject var stepService: HealthKitStepService
    @EnvironmentObject var planStore: PlanStore
    @EnvironmentObject var workoutStore: WorkoutStore
    @Environment(\.scenePhase) var scenePhase
    @State private var showingQuickStart = false
    @AppStorage("cycleStartDate") private var cycleStartDateInterval: Double = Date().timeIntervalSince1970
    let syncTimer = Timer.publish(every: 30, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            TabView {
                TodayView()
                    .tabItem { Label("Home", systemImage: "house.fill") }
                HistoryView()
                    .tabItem { Label("History", systemImage: "clock.fill") }
                RoutinesView()
                    .tabItem { Label("Routines", systemImage: "dumbbell.fill") }
                ProfileView()
                    .tabItem { Label("Profile", systemImage: "person.circle.fill") }
            }
            .tint(DesignTokens.Muscle.chest)

            Button {
                showingQuickStart = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "play.fill")
                        .font(.system(size: 13, weight: .bold))
                    Text("Start workout")
                        .font(.system(size: 15, weight: .heavy))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
                .background(LinearGradient.energy(DesignTokens.Brand.orange500), in: Capsule())
                .ctaShadow(tint: DesignTokens.Brand.orange500)
            }
            .buttonStyle(.plain)
            .padding(.trailing, 18)
            .padding(.bottom, 86)
        }
        .fullScreenCover(isPresented: $showingQuickStart) {
            NavigationStack {
                WorkoutLoggingView(template: quickStartTemplate,
                                   sessions: workoutStore.sessions)
            }
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active { Task { await stepService.refreshTodaySteps() } }
        }
        .onReceive(syncTimer) { _ in
            Task { await stepService.refreshTodaySteps() }
        }
    }

    private var quickStartTemplate: WorkoutTemplate {
        planStore.plan.template(for: Date(),
                                cycleStartDate: Date(timeIntervalSince1970: cycleStartDateInterval))
    }
}
