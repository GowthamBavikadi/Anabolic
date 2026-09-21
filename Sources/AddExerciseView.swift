import SwiftUI

struct AddExerciseView: View {
    @EnvironmentObject var workoutStore: WorkoutStore
    @Environment(\.dismiss) private var dismiss
    var initialName: String = ""
    var onCreated: (ExerciseDefinition) -> Void

    @State private var name: String = ""
    @State private var bodyPart: String = "Push"

    private let bodyParts = ["Push", "Pull", "Legs", "Custom"]

    var body: some View {
        NavigationStack {
            Form {
                Section("Exercise") {
                    TextField("Name", text: $name)
                    Picker("Category", selection: $bodyPart) {
                        ForEach(bodyParts, id: \.self) { Text($0) }
                    }
                }
                .listRowBackground(Theme.card)
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .navigationTitle("New Exercise")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
                        let exercise = workoutStore.addCustomExercise(name: trimmedName, bodyPart: bodyPart)
                        onCreated(exercise)
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear { name = initialName }
        }
        .preferredColorScheme(.dark)
    }
}

