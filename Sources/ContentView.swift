import SwiftUI
import Combine
import WidgetKit
import SwiftData

enum Tab {
    case home, log, workout, reports
}

struct ContentView: View {
    @StateObject private var store: NutritionStore
    @StateObject private var workoutStore: WorkoutStore
    @State private var selection: Tab = .home

    init(context: ModelContext) {
        _store = StateObject(wrappedValue: NutritionStore(context: context))
        _workoutStore = StateObject(wrappedValue: WorkoutStore(context: context))
    }

    @State private var workoutResetID = UUID()

    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $selection) {
                HomeView(onNavigateToLog: { selection = .log })
                    .environmentObject(store)
                    .environmentObject(workoutStore)
                    .tag(Tab.home)
                    .toolbar(.hidden, for: .tabBar)

                LogView()
                    .environmentObject(store)
                    .tag(Tab.log)
                    .toolbar(.hidden, for: .tabBar)

                BodyMapView()
                    .id(workoutResetID)
                    .environmentObject(workoutStore)
                    .tag(Tab.workout)
                    .toolbar(.hidden, for: .tabBar)

                ReportsView()
                    .environmentObject(store)
                    .environmentObject(workoutStore)
                    .tag(Tab.reports)
                    .toolbar(.hidden, for: .tabBar)
            }

            // Apple Health–style floating capsule tab bar
            FloatingTabBar(selection: $selection, onReselect: { tab in
                if tab == .workout {
                    workoutResetID = UUID()
                }
                // Add others if needed
            })
        }
        .preferredColorScheme(.dark)
        .tint(.orange)
    }
}

// MARK: - Floating Tab Bar

private struct FloatingTabBar: View {
    @Binding var selection: Tab
    var onReselect: ((Tab) -> Void)
    @Namespace private var animation

    private let tabs: [(Tab, String, String, String)] = [
        (.home,    "Home",    "house",       "house.fill"),
        (.log,     "Log",     "plus.circle", "plus.circle.fill"),
        (.workout, "Workout", "dumbbell",    "dumbbell.fill"),
        (.reports, "Reports", "chart.bar",   "chart.bar.fill")
    ]

    /// Drag offset during a swipe gesture
    @State private var dragOffset: CGFloat = 0
    @State private var isDragging = false

    private func tabIndex(_ tab: Tab) -> Int {
        tabs.firstIndex(where: { $0.0 == tab }) ?? 0
    }

    var body: some View {
        if #available(iOS 26.0, *) {
            GeometryReader { geo in
                let tabWidth = (geo.size.width - 12) / CGFloat(tabs.count) // minus padding
                let currentIndex = CGFloat(tabIndex(selection))
                let targetX = currentIndex * tabWidth
                let clampedOffset = max(0, min(targetX + dragOffset, tabWidth * CGFloat(tabs.count - 1)))

                ZStack(alignment: .leading) {
                    // Sliding glass bubble
                    Capsule()
                        .fill(Color.white.opacity(0.14))
                        .frame(width: tabWidth, height: 56)
                        .offset(x: clampedOffset)
                        .animation(isDragging ? nil : .spring(response: 0.35, dampingFraction: 0.82), value: clampedOffset)

                    // Tab buttons
                    HStack(spacing: 0) {
                        ForEach(Array(tabs.enumerated()), id: \.element.0) { index, item in
                            let (tab, title, icon, activeIcon) = item
                            let isActive = selection == tab

                            Button {
                                if isActive {
                                    onReselect(tab)
                                } else {
                                    withAnimation(.spring(response: 0.35, dampingFraction: 0.82)) {
                                        selection = tab
                                    }
                                }
                            } label: {
                                VStack(spacing: 4) {
                                    Image(systemName: isActive ? activeIcon : icon)
                                        .font(.system(size: 20, weight: isActive ? .semibold : .regular))
                                        .foregroundStyle(isActive ? .white : Theme.textTertiary)

                                    Text(title)
                                        .font(.system(size: 10, weight: isActive ? .bold : .medium, design: .rounded))
                                        .foregroundStyle(isActive ? .white : Theme.textTertiary)
                                }
                                .frame(width: tabWidth, height: 56)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .gesture(
                    DragGesture(minimumDistance: 8)
                        .onChanged { value in
                            isDragging = true
                            dragOffset = value.translation.width
                        }
                        .onEnded { value in
                            isDragging = false
                            let currentIdx = tabIndex(selection)
                            let rawNewIdx = CGFloat(currentIdx) + (dragOffset / tabWidth)
                            let snappedIdx = max(0, min(tabs.count - 1, Int(rawNewIdx.rounded())))
                            dragOffset = 0
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.82)) {
                                selection = tabs[snappedIdx].0
                            }
                        }
                )
            }
            .frame(height: 56)
            .padding(.horizontal, 6)
            .padding(.vertical, 6)
            .glassEffect()
            .clipShape(Capsule())
            .overlay(Capsule().strokeBorder(Color.white.opacity(0.10), lineWidth: 1))
            .padding(.horizontal, 16)
            .padding(.bottom, 8)
            .ignoresSafeArea(.keyboard, edges: .bottom)
        } else {
            // Fallback on earlier versions
        }
    }
}

// MARK: - Preview

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(
        for: SDFoodEntry.self, SDWaterEntry.self, SDFavoriteFood.self,
            SDNutritionGoal.self, SDExerciseDefinition.self,
            SDWorkoutLogEntry.self, SDPersonalRecord.self,
        configurations: config
    )
    return ContentView(context: container.mainContext)
        .modelContainer(container)
}
