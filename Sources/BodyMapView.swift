import SwiftUI

// MARK: - Smooth Anatomical Muscle Region Shape (Catmull-Rom / Rounded Bezier Path)

struct MuscleRegionShape: Shape {
    let points: [CGPoint] // Normalized 0-1 relative to the image display frame
    var smooth: Bool = true

    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard points.count >= 3 else { return path }

        let scaled = points.map { CGPoint(x: $0.x * rect.width, y: $0.y * rect.height) }

        if !smooth {
            path.move(to: scaled[0])
            for pt in scaled.dropFirst() {
                path.addLine(to: pt)
            }
            path.closeSubpath()
            return path
        }

        // Smooth closed quadratic curve through midpoints so muscle masks have organic anatomical contours
        let count = scaled.count
        let firstMid = CGPoint(
            x: (scaled[count - 1].x + scaled[0].x) * 0.5,
            y: (scaled[count - 1].y + scaled[0].y) * 0.5
        )
        path.move(to: firstMid)

        for i in 0..<count {
            let current = scaled[i]
            let next = scaled[(i + 1) % count]
            let mid = CGPoint(x: (current.x + next.x) * 0.5, y: (current.y + next.y) * 0.5)
            path.addQuadCurve(to: mid, control: current)
        }
        path.closeSubpath()
        return path
    }
}

// MARK: - Body Map View

struct BodyMapView: View {
    @EnvironmentObject var workoutStore: WorkoutStore
    @State private var selectedMuscle: MuscleGroup? = nil
    @State private var searchText = ""
    @State private var currentAngle: AnatomyViewAngle = .front
    @State private var isKeyboardVisible = false
    @State private var showStopConfirm = false
    @State private var selectedSplitBucket: String = "All"
    @State private var dismissedSessionID: UUID? = nil

    private var filteredCatalogExercises: [ExerciseDefinition] {
        guard !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return [] }
        return workoutStore.exerciseCatalog.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            $0.bodyPart.localizedCaseInsensitiveContains(searchText)
        }
    }

    private var recoveryMap: [MuscleGroup: MuscleRecoverySnapshot] {
        workoutStore.allMuscleRecoverySnapshots(dayOffset: 0)
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottomLeading) {
                if let selected = selectedMuscle {
                    DynamicMuscleAuroraBackground(
                        primaryColor: selected.primaryColor,
                        secondaryColor: selected.secondaryColor,
                        recoveryColor: recoveryMap[selected]?.stage.badgeColor,
                        intensity: 0.26
                    )
                    .animation(.easeInOut(duration: 0.55), value: selected)
                } else {
                    AmbientCanvasBackground(
                        primaryColor: Color(white: 0.28),
                        secondaryColor: Color(white: 0.16),
                        intensity: 0.10
                    )
                }

                if let selected = selectedMuscle {
                    // MARK: - STATE B: Muscle Focus & Exercise Logger
                    MuscleExerciseListView(
                        initialMuscle: selected,
                        recoveryMap: recoveryMap,
                        onBack: {
                            withAnimation(.spring(response: 0.38, dampingFraction: 0.82)) {
                                selectedMuscle = nil
                            }
                        },
                        onSwitchMuscle: { newMuscle in
                            withAnimation(.spring(response: 0.30, dampingFraction: 0.82)) {
                                selectedMuscle = newMuscle
                            }
                        }
                    )
                    .id(selected.rawValue)
                    .transition(.asymmetric(
                        insertion: .opacity.combined(with: .move(edge: .bottom)),
                        removal: .opacity
                    ))
                    // Right-side swipe to go back to full body map
                    .simultaneousGesture(
                        DragGesture(minimumDistance: 30)
                            .onEnded { value in
                                let isRightSwipe = value.translation.width > 60
                                let isHorizontal = abs(value.translation.width) > abs(value.translation.height) * 1.2
                                let startsOnRight = value.startLocation.x > UIScreen.main.bounds.width * 0.40
                                if isHorizontal && isRightSwipe && startsOnRight {
                                    withAnimation(.spring(response: 0.38, dampingFraction: 0.82)) {
                                        selectedMuscle = nil
                                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    }
                                }
                            }
                    )

                    // Floating Mini-Body Switcher (Docks to Left Screen Edge as '>' Tab When Swiped Left)
                    if !isKeyboardVisible {
                        MiniBodySwitcher(
                            selectedMuscle: selected,
                            recoveryMap: recoveryMap,
                            onSelectMuscle: { tapped in
                                withAnimation(.spring(response: 0.30, dampingFraction: 0.82)) {
                                    selectedMuscle = tapped
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                }
                            },
                            onExpandToFullBody: {
                                withAnimation(.spring(response: 0.38, dampingFraction: 0.82)) {
                                    selectedMuscle = nil
                                }
                            }
                        )
                        .padding(.bottom, 96)
                        .transition(.scale(scale: 0.75).combined(with: .opacity))
                    }
                } else {
                    // MARK: - STATE A: Full Anatomical Body Map Home
                    VStack(spacing: 0) {
                        topHeaderBar

                        if let completed = workoutStore.lastCompletedSession,
                           Calendar.current.isDateInToday(completed.endDate),
                           dismissedSessionID != completed.id {
                            completedSessionBanner(completed)
                                .padding(.horizontal, 20)
                                .padding(.top, 8)
                                .transition(.move(edge: .top).combined(with: .opacity))
                        }

                        if !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            quickSearchOverlay
                        } else {
                            FullBodyMapCanvas(
                                currentAngle: $currentAngle,
                                selectedMuscle: $selectedMuscle,
                                selectedSplitBucket: $selectedSplitBucket,
                                showStopConfirm: $showStopConfirm,
                                recoveryMap: recoveryMap,
                                onSelectMuscle: { muscle in
                                    withAnimation(.spring(response: 0.38, dampingFraction: 0.82)) {
                                        currentAngle = muscle.isAnterior ? .front : .back
                                        selectedMuscle = muscle
                                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                    }
                                }
                            )
                        }
                    }
                    .transition(.opacity)
                }
            }
            .navigationBarHidden(true)
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
                isKeyboardVisible = true
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
                isKeyboardVisible = false
            }
            .confirmationDialog(
                workoutStore.isSessionActive ? "End Workout Session?" : "",
                isPresented: $showStopConfirm,
                titleVisibility: .visible
            ) {
                Button("Stop & Save Session", role: .destructive) {
                    workoutStore.stopSession()
                }
                Button("Cancel Session", role: .destructive) {
                    workoutStore.cancelSession()
                }
                Button("Keep Going", role: .cancel) {}
            } message: {
                if let start = workoutStore.sessionStartTime {
                    Text("Started at \(start.formatted(date: .omitted, time: .shortened)). Save or discard this session.")
                }
            }
        }
    }

    private func completedSessionBanner(_ session: RecordedWorkoutSession) -> some View {
        let trainedCount = workoutStore.trainedMusclesToday.count
        return HStack(spacing: 10) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.white.opacity(0.85))

            VStack(alignment: .leading, spacing: 2) {
                Text("Workout Logged • \(session.formattedDuration)")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text("\(trainedCount) muscle group\(trainedCount == 1 ? "" : "s") trained today")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.textSecondary)
            }

            Spacer()

            Button {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                    dismissedSessionID = session.id
                }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Theme.textTertiary)
                    .frame(width: 24, height: 24)
                    .background(Theme.pill, in: Circle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
        )
    }

    private var topHeaderBar: some View {
        VStack(spacing: 10) {
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("WORKOUT • \(workoutStore.activeSplit.rawValue.uppercased())")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.textSecondary)
                        .tracking(1.2)
                    Text("Muscle Map")
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                }

                Spacer()

                NavigationLink {
                    PersonalRecordsView()
                } label: {
                    Image(systemName: "trophy.fill")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color(red: 0.82, green: 0.62, blue: 0.24))
                        .frame(width: 36, height: 36)
                        .background(Theme.cardAlt, in: Circle())
                        .overlay(Circle().strokeBorder(Theme.border, lineWidth: 1))
                }

                NavigationLink {
                    WorkoutSettingsView()
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .background(Theme.cardAlt, in: Circle())
                        .overlay(Circle().strokeBorder(Theme.border, lineWidth: 1))
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 6)

            CapsuleSearchBar(text: $searchText, placeholder: "Search any exercise or muscle")
        }
    }

    private var quickSearchOverlay: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(filteredCatalogExercises) { exercise in
                    let muscle = exercise.primaryMuscle
                    let snap = recoveryMap[muscle]
                    NavigationLink {
                        ExerciseLogView(exercise: exercise)
                    } label: {
                        HStack(spacing: 12) {
                            HealthBadge(
                                icon: muscle.icon,
                                colors: muscle.tileGradient,
                                size: 38,
                                iconSize: 16
                            )
                            VStack(alignment: .leading, spacing: 2) {
                                Text(exercise.name)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.white)
                                HStack(spacing: 6) {
                                    Text(muscle.rawValue)
                                        .font(.caption)
                                        .foregroundStyle(muscle.primaryColor)
                                    if let snap, snap.stage != .rested {
                                        Text("• \(snap.stage.shortLabel)")
                                            .font(.caption2.weight(.semibold))
                                            .foregroundStyle(snap.stage.badgeColor)
                                    }
                                }
                            }
                            Spacer()
                            if let top = workoutStore.previousTopSet(for: exercise.name) {
                                Text("\(Int(top.weight))kg × \(top.reps)")
                                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                                    .foregroundStyle(Theme.textSecondary)
                            }
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Theme.textTertiary)
                        }
                        .padding(14)
                        .healthCard(radius: 16)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 120)
        }
    }
}

// MARK: - Anatomy View Angle

enum AnatomyViewAngle: String, CaseIterable {
    case front = "Anterior"
    case back  = "Posterior"
}

// MARK: - Canonical Anatomical Contours (Zero-Bleed Normalized Coordinates)

enum AnatomyCoordinates {
    static let front: [MuscleGroup: [[CGPoint]]] = [
        .traps: [[
            CGPoint(x: 0.422, y: 0.205), CGPoint(x: 0.452, y: 0.212),
            CGPoint(x: 0.476, y: 0.172), CGPoint(x: 0.500, y: 0.168),
            CGPoint(x: 0.524, y: 0.172), CGPoint(x: 0.548, y: 0.212),
            CGPoint(x: 0.578, y: 0.205), CGPoint(x: 0.556, y: 0.226),
            CGPoint(x: 0.500, y: 0.220), CGPoint(x: 0.444, y: 0.226)
        ]],
        .chest: [
            // Left pec
            [CGPoint(x: 0.422, y: 0.218), CGPoint(x: 0.496, y: 0.220),
             CGPoint(x: 0.496, y: 0.282), CGPoint(x: 0.435, y: 0.280),
             CGPoint(x: 0.412, y: 0.252)],
            // Right pec
            [CGPoint(x: 0.504, y: 0.220), CGPoint(x: 0.578, y: 0.218),
             CGPoint(x: 0.588, y: 0.252), CGPoint(x: 0.565, y: 0.280),
             CGPoint(x: 0.504, y: 0.282)]
        ],
        .shoulders: [
            // Left deltoid
            [CGPoint(x: 0.368, y: 0.220), CGPoint(x: 0.410, y: 0.204),
             CGPoint(x: 0.418, y: 0.220), CGPoint(x: 0.415, y: 0.264),
             CGPoint(x: 0.378, y: 0.270), CGPoint(x: 0.362, y: 0.245)],
            // Right deltoid
            [CGPoint(x: 0.582, y: 0.220), CGPoint(x: 0.590, y: 0.204),
             CGPoint(x: 0.632, y: 0.220), CGPoint(x: 0.638, y: 0.245),
             CGPoint(x: 0.622, y: 0.270), CGPoint(x: 0.585, y: 0.264)]
        ],
        .biceps: [
            // Left bicep
            [CGPoint(x: 0.365, y: 0.268), CGPoint(x: 0.412, y: 0.272),
             CGPoint(x: 0.414, y: 0.336), CGPoint(x: 0.392, y: 0.350),
             CGPoint(x: 0.360, y: 0.344), CGPoint(x: 0.354, y: 0.298)],
            // Right bicep
            [CGPoint(x: 0.588, y: 0.272), CGPoint(x: 0.635, y: 0.268),
             CGPoint(x: 0.646, y: 0.298), CGPoint(x: 0.640, y: 0.344),
             CGPoint(x: 0.608, y: 0.350), CGPoint(x: 0.586, y: 0.336)]
        ],
        .abs: [[
            CGPoint(x: 0.442, y: 0.286), CGPoint(x: 0.500, y: 0.284),
            CGPoint(x: 0.558, y: 0.286), CGPoint(x: 0.556, y: 0.365),
            CGPoint(x: 0.546, y: 0.438), CGPoint(x: 0.500, y: 0.462),
            CGPoint(x: 0.454, y: 0.438), CGPoint(x: 0.444, y: 0.365)
        ]],
        .forearms: [
            // Left forearm
            [CGPoint(x: 0.355, y: 0.342), CGPoint(x: 0.398, y: 0.350),
             CGPoint(x: 0.388, y: 0.402), CGPoint(x: 0.342, y: 0.442),
             CGPoint(x: 0.292, y: 0.464), CGPoint(x: 0.282, y: 0.432),
             CGPoint(x: 0.322, y: 0.370)],
            // Right forearm
            [CGPoint(x: 0.602, y: 0.350), CGPoint(x: 0.645, y: 0.342),
             CGPoint(x: 0.678, y: 0.370), CGPoint(x: 0.718, y: 0.432),
             CGPoint(x: 0.708, y: 0.464), CGPoint(x: 0.658, y: 0.442),
             CGPoint(x: 0.612, y: 0.402)]
        ],
        .quads: [
            // Left quad
            [CGPoint(x: 0.432, y: 0.438), CGPoint(x: 0.495, y: 0.456),
             CGPoint(x: 0.492, y: 0.565), CGPoint(x: 0.482, y: 0.658),
             CGPoint(x: 0.434, y: 0.662), CGPoint(x: 0.412, y: 0.565)],
            // Right quad
            [CGPoint(x: 0.505, y: 0.456), CGPoint(x: 0.568, y: 0.438),
             CGPoint(x: 0.588, y: 0.565), CGPoint(x: 0.566, y: 0.662),
             CGPoint(x: 0.518, y: 0.658), CGPoint(x: 0.508, y: 0.565)]
        ],
        .calves: [
            // Left calf
            [CGPoint(x: 0.426, y: 0.678), CGPoint(x: 0.484, y: 0.674),
             CGPoint(x: 0.482, y: 0.760), CGPoint(x: 0.464, y: 0.852),
             CGPoint(x: 0.438, y: 0.850), CGPoint(x: 0.414, y: 0.742)],
            // Right calf
            [CGPoint(x: 0.516, y: 0.674), CGPoint(x: 0.574, y: 0.678),
             CGPoint(x: 0.586, y: 0.742), CGPoint(x: 0.562, y: 0.850),
             CGPoint(x: 0.536, y: 0.852), CGPoint(x: 0.518, y: 0.760)]
        ]
    ]

    static let back: [MuscleGroup: [[CGPoint]]] = [
        .traps: [[
            CGPoint(x: 0.468, y: 0.155), CGPoint(x: 0.532, y: 0.155),
            CGPoint(x: 0.575, y: 0.216), CGPoint(x: 0.548, y: 0.270),
            CGPoint(x: 0.500, y: 0.320), CGPoint(x: 0.452, y: 0.270),
            CGPoint(x: 0.425, y: 0.216)
        ]],
        .shoulders: [
            // Left rear delt
            [CGPoint(x: 0.422, y: 0.216), CGPoint(x: 0.385, y: 0.216),
             CGPoint(x: 0.368, y: 0.245), CGPoint(x: 0.372, y: 0.274),
             CGPoint(x: 0.415, y: 0.266)],
            // Right rear delt
            [CGPoint(x: 0.578, y: 0.216), CGPoint(x: 0.615, y: 0.216),
             CGPoint(x: 0.632, y: 0.245), CGPoint(x: 0.628, y: 0.274),
             CGPoint(x: 0.585, y: 0.266)]
        ],
        .lats: [
            // Left lat
            [CGPoint(x: 0.415, y: 0.268), CGPoint(x: 0.460, y: 0.282),
             CGPoint(x: 0.485, y: 0.330), CGPoint(x: 0.460, y: 0.388),
             CGPoint(x: 0.428, y: 0.354)],
            // Right lat
            [CGPoint(x: 0.585, y: 0.268), CGPoint(x: 0.572, y: 0.354),
             CGPoint(x: 0.540, y: 0.388), CGPoint(x: 0.515, y: 0.330),
             CGPoint(x: 0.540, y: 0.282)]
        ],
        .triceps: [
            // Left tricep
            [CGPoint(x: 0.414, y: 0.270), CGPoint(x: 0.374, y: 0.274),
             CGPoint(x: 0.358, y: 0.342), CGPoint(x: 0.404, y: 0.346)],
            // Right tricep
            [CGPoint(x: 0.586, y: 0.270), CGPoint(x: 0.596, y: 0.346),
             CGPoint(x: 0.642, y: 0.342), CGPoint(x: 0.626, y: 0.274)]
        ],
        .forearms: [
            // Left forearm
            [CGPoint(x: 0.392, y: 0.344), CGPoint(x: 0.345, y: 0.356),
             CGPoint(x: 0.285, y: 0.442), CGPoint(x: 0.258, y: 0.478),
             CGPoint(x: 0.302, y: 0.480), CGPoint(x: 0.384, y: 0.402)],
            // Right forearm
            [CGPoint(x: 0.608, y: 0.344), CGPoint(x: 0.616, y: 0.402),
             CGPoint(x: 0.698, y: 0.480), CGPoint(x: 0.742, y: 0.478),
             CGPoint(x: 0.715, y: 0.442), CGPoint(x: 0.655, y: 0.356)]
        ],
        .lowerBack: [[
            CGPoint(x: 0.464, y: 0.356), CGPoint(x: 0.500, y: 0.336),
            CGPoint(x: 0.536, y: 0.356), CGPoint(x: 0.530, y: 0.420),
            CGPoint(x: 0.500, y: 0.442), CGPoint(x: 0.470, y: 0.420)]
        ],
        .glutes: [
            // Left glute
            [CGPoint(x: 0.446, y: 0.418), CGPoint(x: 0.422, y: 0.465),
             CGPoint(x: 0.430, y: 0.518), CGPoint(x: 0.496, y: 0.504),
             CGPoint(x: 0.498, y: 0.446)],
            // Right glute
            [CGPoint(x: 0.502, y: 0.446), CGPoint(x: 0.504, y: 0.504),
             CGPoint(x: 0.570, y: 0.518), CGPoint(x: 0.578, y: 0.465),
             CGPoint(x: 0.554, y: 0.418)]
        ],
        .hamstrings: [
            // Left hamstring
            [CGPoint(x: 0.422, y: 0.518), CGPoint(x: 0.494, y: 0.516),
             CGPoint(x: 0.484, y: 0.664), CGPoint(x: 0.432, y: 0.662)],
            // Right hamstring
            [CGPoint(x: 0.506, y: 0.516), CGPoint(x: 0.578, y: 0.518),
             CGPoint(x: 0.568, y: 0.662), CGPoint(x: 0.516, y: 0.664)]
        ],
        .calves: [
            // Left calf
            [CGPoint(x: 0.436, y: 0.668), CGPoint(x: 0.488, y: 0.674),
             CGPoint(x: 0.484, y: 0.775), CGPoint(x: 0.462, y: 0.875),
             CGPoint(x: 0.436, y: 0.870), CGPoint(x: 0.422, y: 0.750)],
            // Right calf
            [CGPoint(x: 0.512, y: 0.674), CGPoint(x: 0.564, y: 0.668),
             CGPoint(x: 0.578, y: 0.750), CGPoint(x: 0.564, y: 0.870),
             CGPoint(x: 0.538, y: 0.875), CGPoint(x: 0.516, y: 0.775)]
        ]
    ]
}

// MARK: - Reusable Anatomy Figure Canvas (Used by Both Full Map & Mini-Map)

struct AnatomyFigureCanvas: View {
    let angle: AnatomyViewAngle
    let selectedMuscle: MuscleGroup?
    let recoveryMap: [MuscleGroup: MuscleRecoverySnapshot]
    var highlightedSplitMuscles: Set<MuscleGroup>? = nil
    var isMini: Bool = false
    var onSelectMuscle: (MuscleGroup) -> Void

    private var polygons: [MuscleGroup: [[CGPoint]]] {
        angle == .front ? AnatomyCoordinates.front : AnatomyCoordinates.back
    }

    private var imageName: String {
        angle == .front ? "body_anterior" : "body_posterior"
    }

    var body: some View {
        let baseImage = Image(imageName)
            .resizable()
            .scaledToFit()

        let bodyMask = baseImage
            .contrast(3.5)
            .luminanceToAlpha()

        baseImage
            .opacity(0.001)
            .overlay(
                GeometryReader { _ in
                    ZStack {
                        // LAYER 1: Visible anatomical linework + multi-day muscle recovery heatmap clipped to silhouette
                        ZStack {
                            // Visible muscle striations, ribs & contours
                            Image(imageName)
                                .resizable()
                                .scaledToFit()
                                .contrast(1.3)
                                .saturation(0.0)
                                .opacity(0.48)
                                .blendMode(.screen)

                            // Subtle split-bucket outline highlight when user filters by Upper / Lower
                            if let splitSet = highlightedSplitMuscles {
                                ForEach(MuscleGroup.allCases.filter { polygons[$0] != nil && splitSet.contains($0) && selectedMuscle != $0 }, id: \.self) { splitMuscle in
                                    if let regions = polygons[splitMuscle],
                                       (recoveryMap[splitMuscle]?.stage ?? .rested) == .rested {
                                        ForEach(0..<regions.count, id: \.self) { idx in
                                            MuscleRegionShape(points: regions[idx], smooth: true)
                                                .fill(Color.white.opacity(0.08))
                                                .overlay(
                                                    MuscleRegionShape(points: regions[idx], smooth: true)
                                                        .stroke(Color.white.opacity(0.20), lineWidth: isMini ? 0.5 : 0.8)
                                                )
                                        }
                                    }
                                }
                            }

                            // Multi-Day Muscle Fatigue & Recovery Heatmap (Darker, refined shades)
                            ForEach(MuscleGroup.allCases.filter { polygons[$0] != nil && selectedMuscle != $0 }, id: \.self) { muscle in
                                if let snapshot = recoveryMap[muscle],
                                   snapshot.stage != .rested,
                                   let regions = polygons[muscle] {
                                    ForEach(0..<regions.count, id: \.self) { idx in
                                        ZStack {
                                            MuscleRegionShape(points: regions[idx], smooth: true)
                                                .fill(
                                                    LinearGradient(
                                                        colors: snapshot.stage.bodyMapGradient,
                                                        startPoint: .topLeading,
                                                        endPoint: .bottomTrailing
                                                    )
                                                )
                                                .blur(radius: isMini ? 1.5 : 2.5)
                                                .opacity(snapshot.stage.bodyMapOpacity)

                                            if snapshot.stage == .exhausted || snapshot.stage == .recovering {
                                                MuscleRegionShape(points: regions[idx], smooth: true)
                                                    .fill(
                                                        LinearGradient(
                                                            colors: snapshot.stage.bodyMapGradient,
                                                            startPoint: .top,
                                                            endPoint: .bottom
                                                        )
                                                    )
                                                    .opacity(snapshot.stage == .exhausted ? 0.30 : 0.18)
                                                    .blendMode(.plusLighter)

                                                MuscleRegionShape(points: regions[idx], smooth: true)
                                                    .stroke(
                                                        snapshot.stage.badgeColor.opacity(snapshot.stage == .exhausted ? 0.42 : 0.26),
                                                        lineWidth: isMini ? 0.5 : 0.9
                                                    )
                                            }
                                        }
                                    }
                                }
                            }

                            // Active Selected Muscle Highlight (Refined Deep Tone)
                            if let muscle = selectedMuscle,
                               let musclePolygons = polygons[muscle] {
                                ForEach(0..<musclePolygons.count, id: \.self) { idx in
                                    ZStack {
                                        MuscleRegionShape(points: musclePolygons[idx], smooth: true)
                                            .fill(
                                                LinearGradient(
                                                    colors: muscle.tileGradient,
                                                    startPoint: .topLeading,
                                                    endPoint: .bottomTrailing
                                                )
                                            )
                                            .blur(radius: isMini ? 2 : 3.5)
                                            .opacity(0.72)

                                        MuscleRegionShape(points: musclePolygons[idx], smooth: true)
                                            .fill(
                                                LinearGradient(
                                                    colors: muscle.tileGradient,
                                                    startPoint: .top,
                                                    endPoint: .bottom
                                                )
                                            )
                                            .opacity(0.38)
                                            .blendMode(.plusLighter)

                                        MuscleRegionShape(points: musclePolygons[idx], smooth: true)
                                            .stroke(Color.white.opacity(0.45), lineWidth: isMini ? 0.7 : 1.1)
                                    }
                                }
                            }
                        }
                        .compositingGroup()
                        .mask(bodyMask)

                        // LAYER 2: Interactive Hit-Test Regions
                        ForEach(MuscleGroup.allCases.filter { polygons[$0] != nil }, id: \.self) { muscle in
                            if let musclePolygons = polygons[muscle] {
                                ForEach(0..<musclePolygons.count, id: \.self) { idx in
                                    MuscleRegionShape(points: musclePolygons[idx], smooth: true)
                                        .fill(Color.clear)
                                        .contentShape(MuscleRegionShape(points: musclePolygons[idx], smooth: true))
                                        .onTapGesture {
                                            onSelectMuscle(muscle)
                                        }
                                }
                            }
                        }
                    }
                }
            )
    }
}

// MARK: - Full Body Map Canvas (State A with 3D Flip, Split Filter & Grey/White Workout Timer)

struct FullBodyMapCanvas: View {
    @EnvironmentObject var workoutStore: WorkoutStore
    @Binding var currentAngle: AnatomyViewAngle
    @Binding var selectedMuscle: MuscleGroup?
    @Binding var selectedSplitBucket: String
    @Binding var showStopConfirm: Bool
    let recoveryMap: [MuscleGroup: MuscleRecoverySnapshot]
    var onSelectMuscle: (MuscleGroup) -> Void

    private var highlightedSplitSet: Set<MuscleGroup>? {
        guard selectedSplitBucket != "All" else { return nil }
        return Set(workoutStore.activeSplit.muscles(for: selectedSplitBucket))
    }

    var body: some View {
        VStack(spacing: 0) {
            // Segmented Anterior / Posterior Angle Picker
            HStack(spacing: 12) {
                Picker("Angle", selection: $currentAngle) {
                    ForEach(AnatomyViewAngle.allCases, id: \.self) { angle in
                        Text(angle.rawValue).tag(angle)
                    }
                }
                .pickerStyle(.segmented)
                .onChange(of: currentAngle) { _, _ in
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 10)

            // Split Filter Pills on Left + Grey & White Session Timer on Right
            splitAndTimerRow
                .padding(.top, 10)
                .padding(.bottom, 2)

            // 3D Perspective Flip Body Map — Sized to fill the exact range between the top bar and the floating tab bar
            ZStack {
                if currentAngle == .front {
                    AnatomyFigureCanvas(
                        angle: .front,
                        selectedMuscle: selectedMuscle,
                        recoveryMap: recoveryMap,
                        highlightedSplitMuscles: highlightedSplitSet,
                        isMini: false,
                        onSelectMuscle: onSelectMuscle
                    )
                } else {
                    AnatomyFigureCanvas(
                        angle: .back,
                        selectedMuscle: selectedMuscle,
                        recoveryMap: recoveryMap,
                        highlightedSplitMuscles: highlightedSplitSet,
                        isMini: false,
                        onSelectMuscle: onSelectMuscle
                    )
                    // Counter-rotate back layer so coordinate space and hit targets are not mirrored
                    .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
                }
            }
            .rotation3DEffect(
                .degrees(currentAngle == .front ? 0 : 180),
                axis: (x: 0, y: 1, z: 0),
                perspective: 0.35
            )
            .scaleEffect(1.22)
            .offset(y: -4)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.bottom, 76)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 24)
                    .onEnded { value in
                        guard abs(value.translation.width) > abs(value.translation.height) else { return }
                        withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
                            currentAngle = (currentAngle == .front) ? .back : .front
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        }
                    }
            )
        }
    }

    private var splitAndTimerRow: some View {
        HStack(spacing: 6) {
            // Split Buckets (All | Upper | Lower) in clean grey & white
            ForEach(workoutStore.activeSplit.buckets, id: \.self) { bucket in
                let isSelected = selectedSplitBucket == bucket
                let readiness = bucket == "All" ? nil : workoutStore.splitBucketReadiness(bucket, dayOffset: 0)

                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) {
                        selectedSplitBucket = (selectedSplitBucket == bucket && bucket != "All") ? "All" : bucket
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(bucket)
                            .font(.system(size: 12, weight: isSelected ? .bold : .semibold, design: .rounded))
                        if let readiness {
                            Text("\(readiness)%")
                                .font(.system(size: 11, weight: .semibold, design: .rounded))
                                .foregroundStyle(isSelected ? .white.opacity(0.85) : Theme.textTertiary)
                        }
                    }
                    .foregroundStyle(isSelected ? .white : Theme.textSecondary)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 6)
                    .background(
                        isSelected ? Color.white.opacity(0.18) : Theme.cardAlt,
                        in: Capsule()
                    )
                    .overlay(
                        Capsule().strokeBorder(
                            isSelected ? Color.white.opacity(0.32) : Theme.border,
                            lineWidth: 0.8
                        )
                    )
                }
                .buttonStyle(.plain)
            }

            Spacer()

            // Grey & White Workout Session Timer
            greyAndWhiteTimerPill
        }
        .padding(.horizontal, 20)
    }

    @ViewBuilder
    private var greyAndWhiteTimerPill: some View {
        if workoutStore.isSessionActive {
            TimelineView(.periodic(from: .now, by: 1.0)) { context in
                Button {
                    showStopConfirm = true
                } label: {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(Color.white)
                            .frame(width: 6, height: 6)
                            .opacity(Int(context.date.timeIntervalSinceReferenceDate) % 2 == 0 ? 1.0 : 0.35)
                        Text(workoutStore.formattedElapsedTime(at: context.date))
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                            .foregroundStyle(.white)
                        Image(systemName: "stop.fill")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(Color(white: 0.78))
                            .frame(width: 18, height: 18)
                            .background(Color.white.opacity(0.14), in: Circle())
                    }
                    .padding(.horizontal, 11)
                    .padding(.vertical, 6)
                    .background(
                        Capsule()
                            .fill(Color(white: 0.18))
                            .overlay(
                                Capsule()
                                    .strokeBorder(Color.white.opacity(0.32), lineWidth: 1)
                            )
                    )
                }
                .buttonStyle(.plain)
            }
        } else {
            Button {
                workoutStore.startSession()
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "play.fill")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.white)
                    Text("00:00")
                        .font(.system(size: 12, weight: .semibold, design: .monospaced))
                        .foregroundStyle(Color(white: 0.88))
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    Capsule()
                        .fill(Color(white: 0.15))
                        .overlay(
                            Capsule()
                                .strokeBorder(Color.white.opacity(0.20), lineWidth: 1)
                        )
                )
            }
            .buttonStyle(.plain)
        }
    }
}

// MARK: - Mini Body Switcher (State B Floating Tappable Mini-Map — Docks to Left Screen Edge as '>' Tab)

struct MiniBodySwitcher: View {
    let selectedMuscle: MuscleGroup
    let recoveryMap: [MuscleGroup: MuscleRecoverySnapshot]
    var onSelectMuscle: (MuscleGroup) -> Void
    var onExpandToFullBody: () -> Void

    @State private var angle: AnatomyViewAngle = .front
    @State private var isDockedToLeftEdge: Bool = false
    @State private var dragOffsetX: CGFloat = 0

    var body: some View {
        Group {
            if isDockedToLeftEdge {
                // Edge-Docked iOS Picture-in-Picture Handle Flush With Left Screen Edge
                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.82)) {
                        isDockedToLeftEdge = false
                        dragOffsetX = 0
                    }
                } label: {
                    ZStack {
                        UnevenRoundedRectangle(
                            topLeadingRadius: 0,
                            bottomLeadingRadius: 0,
                            bottomTrailingRadius: 14,
                            topTrailingRadius: 14,
                            style: .continuous
                        )
                        .fill(Color(red: 0.22, green: 0.22, blue: 0.24).opacity(0.92))
                        .overlay(
                            UnevenRoundedRectangle(
                                topLeadingRadius: 0,
                                bottomLeadingRadius: 0,
                                bottomTrailingRadius: 14,
                                topTrailingRadius: 14,
                                style: .continuous
                            )
                            .strokeBorder(Color.white.opacity(0.14), lineWidth: 0.8)
                        )

                        Image(systemName: "chevron.right")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.white.opacity(0.88))
                    }
                    .frame(width: 28, height: 92)
                    .shadow(color: .black.opacity(0.45), radius: 8, x: 2, y: 4)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .gesture(
                    DragGesture(minimumDistance: 10)
                        .onEnded { value in
                            if value.translation.width > 12 {
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                withAnimation(.spring(response: 0.34, dampingFraction: 0.82)) {
                                    isDockedToLeftEdge = false
                                    dragOffsetX = 0
                                }
                            }
                        }
                )
                .transition(.move(edge: .leading).combined(with: .opacity))
            } else {
                // Expanded Floating Mini-Body Switcher (Swipe Left to Dock into Screen Edge)
                VStack(spacing: 4) {
                    // Header with flip button and expand icon
                    HStack {
                        Button {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                angle = (angle == .front) ? .back : .front
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            }
                        } label: {
                            HStack(spacing: 2) {
                                Image(systemName: "arrow.triangle.2.circlepath")
                                    .font(.system(size: 8, weight: .bold))
                                Text(angle == .front ? "Ant" : "Post")
                                    .font(.system(size: 8, weight: .bold, design: .rounded))
                            }
                            .foregroundStyle(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(Theme.pill, in: Capsule())
                        }
                        .buttonStyle(.plain)

                        Spacer()

                        Button(action: onExpandToFullBody) {
                            Image(systemName: "arrow.up.left.and.arrow.down.right")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(Theme.textSecondary)
                                .padding(3)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 6)
                    .padding(.top, 6)

                    // Miniature interactive figure
                    AnatomyFigureCanvas(
                        angle: angle,
                        selectedMuscle: selectedMuscle,
                        recoveryMap: recoveryMap,
                        isMini: true,
                        onSelectMuscle: onSelectMuscle
                    )
                    .scaleEffect(1.28)
                    .frame(width: 88, height: 124)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .frame(width: 104, height: 164)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(Theme.borderStrong, lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.40), radius: 10, x: 0, y: 5)
                .padding(.leading, 16)
                .offset(x: dragOffsetX)
                .simultaneousGesture(
                    DragGesture(minimumDistance: 14)
                        .onChanged { value in
                            if value.translation.width < 0 {
                                dragOffsetX = value.translation.width
                            }
                        }
                        .onEnded { value in
                            if value.translation.width < -22 {
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                withAnimation(.spring(response: 0.34, dampingFraction: 0.82)) {
                                    isDockedToLeftEdge = true
                                    dragOffsetX = 0
                                }
                            } else {
                                withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                                    dragOffsetX = 0
                                }
                            }
                        }
                )
                .transition(.move(edge: .leading).combined(with: .opacity))
            }
        }
        .onAppear {
            angle = selectedMuscle.isAnterior ? .front : .back
        }
        .onChange(of: selectedMuscle) { _, newMuscle in
            withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) {
                angle = newMuscle.isAnterior ? .front : .back
            }
        }
    }
}

// MARK: - Capsule Search Bar

struct CapsuleSearchBar: View {
    @Binding var text: String
    var placeholder: String = "Search"

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Theme.textSecondary)
                .font(.system(size: 16, weight: .medium))
            TextField(placeholder, text: $text)
                .foregroundStyle(.white)
                .font(.subheadline)
            if !text.isEmpty {
                Button { text = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Theme.textTertiary)
                        .font(.system(size: 16))
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 11)
        .glassEffect()
        .clipShape(Capsule(style: .continuous))
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(Color.white.opacity(0.10), lineWidth: 1)
        )
        .padding(.horizontal, 20)
    }
}

// MARK: - Muscle Exercise List View (State B Focus View — Zero-Lag Variation Management)

struct MuscleExerciseListView: View {
    @EnvironmentObject var workoutStore: WorkoutStore
    @State private var activeMuscle: MuscleGroup
    @State private var query = ""
    @State private var isAddingInline = false
    @State private var newVariationName = ""
    @State private var isEditingVariations = false

    var recoveryMap: [MuscleGroup: MuscleRecoverySnapshot] = [:]
    var onBack: (() -> Void)? = nil
    var onSwitchMuscle: ((MuscleGroup) -> Void)? = nil

    init(
        muscle: MuscleGroup,
        recoveryMap: [MuscleGroup: MuscleRecoverySnapshot] = [:],
        onBack: (() -> Void)? = nil,
        onSwitchMuscle: ((MuscleGroup) -> Void)? = nil
    ) {
        _activeMuscle = State(initialValue: muscle)
        self.recoveryMap = recoveryMap
        self.onBack = onBack
        self.onSwitchMuscle = onSwitchMuscle
    }

    init(
        initialMuscle: MuscleGroup,
        recoveryMap: [MuscleGroup: MuscleRecoverySnapshot] = [:],
        onBack: (() -> Void)? = nil,
        onSwitchMuscle: ((MuscleGroup) -> Void)? = nil
    ) {
        _activeMuscle = State(initialValue: initialMuscle)
        self.recoveryMap = recoveryMap
        self.onBack = onBack
        self.onSwitchMuscle = onSwitchMuscle
    }

    private var accentColor: Color     { activeMuscle.primaryColor }
    private var accentSecondary: Color { activeMuscle.secondaryColor }

    private var exercises: [ExerciseDefinition] {
        workoutStore.exercises(for: activeMuscle, query: query)
    }

    private var activeRecoverySnapshot: MuscleRecoverySnapshot {
        recoveryMap[activeMuscle] ?? workoutStore.recoverySnapshot(for: activeMuscle, dayOffset: 0)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                // Return to full body button + Live Recovery Status Badge + Edit Variations Button
                HStack(spacing: 8) {
                    if let onBack {
                        Button(action: onBack) {
                            HStack(spacing: 5) {
                                Image(systemName: "chevron.left")
                                    .font(.system(size: 12, weight: .bold))
                                Text("Full Body")
                                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                            }
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(.ultraThinMaterial, in: Capsule())
                            .overlay(Capsule().strokeBorder(Theme.borderStrong, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }

                    Spacer()

                    // Live Muscle Recovery Status Chip
                    let snap = activeRecoverySnapshot
                    HStack(spacing: 5) {
                        Image(systemName: snap.stage.icon)
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(snap.stage.badgeColor)
                        Text(snap.statusSummary)
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(.ultraThinMaterial, in: Capsule())
                    .overlay(
                        Capsule().strokeBorder(
                            snap.stage.badgeColor.opacity(0.40),
                            lineWidth: 1
                        )
                    )

                    // 1-Tap Edit Mode Toggle for Fast Variation Deletion
                    Button {
                        withAnimation(.spring(response: 0.26, dampingFraction: 0.85)) {
                            isEditingVariations.toggle()
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        }
                    } label: {
                        Text(isEditingVariations ? "Done" : "Edit")
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundStyle(isEditingVariations ? .black : .white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(
                                isEditingVariations ? AnyShapeStyle(Color.white) : AnyShapeStyle(.ultraThinMaterial),
                                in: Capsule()
                            )
                            .overlay(Capsule().strokeBorder(Theme.borderStrong, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)

                // Header
                HStack(alignment: .center, spacing: 14) {
                    HealthBadge(
                        icon: activeMuscle.icon,
                        colors: activeMuscle.tileGradient,
                        size: 54,
                        iconSize: 24
                    )
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(exercises.count) EXERCISES • \(activeMuscle.isUpperBody ? "UPPER SPLIT" : "LOWER SPLIT")")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(accentColor)
                            .tracking(1.1)
                        Text(activeMuscle.rawValue)
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                    }
                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 12)

                // Inline Muscle Group Switcher (Switch muscles without going back!)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(MuscleGroup.allCases) { group in
                            let isSelected = group == activeMuscle
                            let groupStage = (recoveryMap[group] ?? workoutStore.recoverySnapshot(for: group, dayOffset: 0)).stage
                            Button {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                    activeMuscle = group
                                    onSwitchMuscle?(group)
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                }
                            } label: {
                                HStack(spacing: 5) {
                                    if groupStage != .rested {
                                        Circle()
                                            .fill(isSelected ? .white : groupStage.badgeColor)
                                            .frame(width: 6, height: 6)
                                    }
                                    Text(group.rawValue)
                                        .font(.system(size: 12, weight: isSelected ? .bold : .medium, design: .rounded))
                                        .foregroundStyle(isSelected ? .white : Theme.textSecondary)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(
                                    isSelected
                                        ? AnyShapeStyle(LinearGradient(colors: group.tileGradient, startPoint: .topLeading, endPoint: .bottomTrailing))
                                        : AnyShapeStyle(.ultraThinMaterial),
                                    in: Capsule()
                                )
                                .overlay(
                                    Capsule()
                                        .strokeBorder(
                                            isSelected ? Color.white.opacity(0.32) : Color.white.opacity(0.10),
                                            lineWidth: 0.8
                                        )
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 14)
                }

                VStack(alignment: .leading, spacing: 16) {
                    CapsuleSearchBar(text: $query, placeholder: "Search \(activeMuscle.rawValue.lowercased()) exercises")

                    VStack(spacing: 0) {
                        ForEach(Array(exercises.enumerated()), id: \.element.id) { index, exercise in
                            VStack(spacing: 0) {
                                HStack(spacing: 0) {
                                    if isEditingVariations {
                                        Button {
                                            deleteVariationInstant(exercise)
                                        } label: {
                                            Image(systemName: "minus.circle.fill")
                                                .font(.system(size: 20, weight: .semibold))
                                                .foregroundStyle(.red)
                                                .padding(.leading, 16)
                                                .padding(.vertical, 14)
                                                .contentShape(Rectangle())
                                        }
                                        .buttonStyle(.plain)
                                        .transition(.move(edge: .leading).combined(with: .opacity))
                                    }

                                    NavigationLink {
                                        ExerciseLogView(exercise: exercise)
                                    } label: {
                                        ExerciseVariationRow(
                                            exercise: exercise,
                                            sessionCount: workoutStore.allSessions(for: exercise.name).count,
                                            previousTop: workoutStore.previousTopSet(for: exercise.name),
                                            todaySetsCount: workoutStore.setsLoggedToday(forExercise: exercise.name),
                                            todayTop: workoutStore.todayTopSet(forExercise: exercise.name),
                                            accentColor: accentColor,
                                            accentSecondary: accentSecondary,
                                            icon: activeMuscle.icon
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                                .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .contextMenu {
                                    Menu {
                                        ForEach(MuscleGroup.allCases) { targetGroup in
                                            if targetGroup != activeMuscle {
                                                Button {
                                                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                                    withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                                                        workoutStore.reassignExercise(named: exercise.name, to: targetGroup)
                                                    }
                                                } label: {
                                                    Label(targetGroup.rawValue, systemImage: targetGroup.icon)
                                                }
                                            }
                                        }
                                    } label: {
                                        Label("Move to Muscle Group", systemImage: "arrow.right.arrow.left")
                                    }

                                    Button(role: .destructive) {
                                        deleteVariationInstant(exercise)
                                    } label: {
                                        Label("Delete Variation", systemImage: "trash")
                                    }
                                }

                                if index < exercises.count - 1 {
                                    Divider()
                                        .background(Color.white.opacity(0.08))
                                        .padding(.leading, 64)
                                }
                            }
                        }
                    }
                    .background(Theme.card.opacity(0.88))
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
                    )
                    .padding(.horizontal, 20)

                    // Inline Add Variation Card (No separate sheet needed!)
                    if isAddingInline {
                        HStack(spacing: 10) {
                            Image(systemName: activeMuscle.icon)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(accentColor)
                                .frame(width: 32, height: 32)
                                .background(accentColor.opacity(0.15), in: Circle())

                            TextField("New \(activeMuscle.rawValue) exercise name...", text: $newVariationName)
                                .font(.body)
                                .foregroundStyle(.white)
                                .submitLabel(.done)
                                .onSubmit { saveInlineVariation() }

                            Button("Cancel") {
                                withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
                                    isAddingInline = false
                                    newVariationName = ""
                                }
                            }
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Theme.textSecondary)

                            Button {
                                saveInlineVariation()
                            } label: {
                                Text("Add")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(accentColor, in: Capsule())
                            }
                            .disabled(newVariationName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .background(Theme.cardAlt, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(accentColor.opacity(0.4), lineWidth: 1)
                        )
                        .padding(.horizontal, 20)
                    } else {
                        Button {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) {
                                isAddingInline = true
                            }
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "plus")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(accentColor)
                                    .frame(width: 32, height: 32)
                                    .background(accentColor.opacity(0.15), in: Circle())
                                Text("Add \(activeMuscle.rawValue) Variation Inline")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.white)
                                Spacer()
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .background(Theme.card.opacity(0.88), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .strokeBorder(accentColor.opacity(0.24), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                        .padding(.horizontal, 20)
                    }
                }
                .padding(.bottom, 160)
            }
        }
        .scrollDismissesKeyboard(.immediately)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
    }

    private func deleteVariationInstant(_ exercise: ExerciseDefinition) {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        withAnimation(.spring(response: 0.25, dampingFraction: 0.86)) {
            workoutStore.deleteExercise(named: exercise.name)
        }
    }

    private func saveInlineVariation() {
        let trimmed = newVariationName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        _ = workoutStore.addCustomExercise(name: trimmed, bodyPart: activeMuscle.rawValue)
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
            newVariationName = ""
            isAddingInline = false
        }
    }
}

// MARK: - Exercise Variation Row

private struct ExerciseVariationRow: View {
    let exercise: ExerciseDefinition
    let sessionCount: Int
    let previousTop: SetEntry?
    var todaySetsCount: Int = 0
    var todayTop: SetEntry? = nil
    let accentColor: Color
    let accentSecondary: Color
    let icon: String

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .background(
                    LinearGradient(
                        colors: [accentColor.opacity(0.65), accentSecondary.opacity(0.35)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                )
            VStack(alignment: .leading, spacing: 2) {
                Text(exercise.name)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                if let top = previousTop {
                    Text("Best: \(Int(top.weight))kg × \(top.reps) • \(sessionCount) session\(sessionCount == 1 ? "" : "s")")
                        .font(.system(size: 12, design: .rounded))
                        .foregroundStyle(Theme.textSecondary)
                } else {
                    Text("Tap to log sets")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.textTertiary)
                }
            }
            Spacer()

            if todaySetsCount > 0 {
                HStack(spacing: 4) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 11, weight: .bold))
                    if let todayTop {
                        Text("\(todaySetsCount)s • \(Int(todayTop.weight))×\(todayTop.reps)")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                    } else {
                        Text("\(todaySetsCount) set\(todaySetsCount == 1 ? "" : "s")")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                    }
                }
                .foregroundStyle(.white.opacity(0.9))
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(Color.white.opacity(0.14), in: Capsule())
            } else {
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Theme.textTertiary)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .contentShape(Rectangle())
    }
}
