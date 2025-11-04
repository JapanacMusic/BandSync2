import SwiftUI
import FirebaseFirestore

struct EventCreationView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var authVM: AuthViewModel

    // POLJA
    @State private var title = ""
    @State private var performer = ""
    @State private var place = ""
    @State private var venue = ""
    @State private var description = ""
    @State private var selectedDate = Date()
    @State private var time = Date()
    @State private var isSaving = false
    @State private var currentMonthOffset = 0

    // ✅ GRUPE
    @State private var groups: [GroupModel] = []
    @State private var selectedGroupId: String = ""  // ✅ sada default bez grupe

    private var calendar = Calendar(identifier: .gregorian)
    private let days = ["Pon","Uto","Sre","Čet","Pet","Sub","Ned"]

    private var displayMonth: Date {
        calendar.date(byAdding: .month, value: currentMonthOffset, to: Date()) ?? Date()
    }

    var body: some View {
        NavigationStack {
            ZStack {
                // 🌿 Pozadina
                LinearGradient(
                    gradient: Gradient(colors: [
                        Color(red: 8/255, green: 29/255, blue: 21/255),
                        Color(red: 39/255, green: 71/255, blue: 53/255)
                    ]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 20) {
                        Text("Dodaj novi event")
                            .font(.title2.bold())
                            .foregroundColor(.white)
                            .padding(.top, 10)

                        // ✅ GRUPA (picker)
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Grupa")
                                .foregroundColor(.white.opacity(0.8))
                                .font(.callout.weight(.medium))
                                .padding(.horizontal, 20)

                            Picker("", selection: $selectedGroupId) {

                                // ✅ NOVO: Privatni event bez grupe
                                Text("Bez grupe").tag("")

                                // ✅ postojeće grupe
                                ForEach(groups, id: \.id) { g in
                                    Text(g.name).tag(g.id)
                                }
                            }
                            .pickerStyle(.menu)
                            .tint(.white)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 8)
                            .background(Color.white.opacity(0.12))
                            .cornerRadius(10)
                        }

                        // 🔹 Naziv događaja
                        HStack {
                            Text("Naziv:")
                                .foregroundColor(.white.opacity(0.8))
                                .frame(width: 70, alignment: .leading)
                            ZStack(alignment: .leading) {
                                if title.isEmpty {
                                    Text("Unesi naziv događaja")
                                        .foregroundColor(.white.opacity(0.4))
                                }
                                TextField("", text: $title)
                                    .foregroundColor(.white)
                                    .padding(8)
                                    .background(Color.white.opacity(0.12))
                                    .cornerRadius(8)
                            }
                        }
                        .padding(.horizontal, 20)

                        // 🔹 Izvođač / Mesto / Objekat
                        HStack(spacing: 10) {
                            CompactField(text: $performer, placeholder: "Izvođač")
                            CompactField(text: $place, placeholder: "Mesto")
                            CompactField(text: $venue, placeholder: "Objekat")
                        }
                        .padding(.horizontal, 20)

                        // 🔹 KALENDAR
                        VStack(spacing: 12) {
                            HStack {
                                Button { currentMonthOffset -= 1 } label: {
                                    Image(systemName: "chevron.left.circle.fill")
                                        .foregroundColor(.red)
                                        .font(.system(size: 20))
                                }
                                Spacer()
                                Text(displayMonth.formatted(.dateTime.month(.wide).year()))
                                    .font(.headline.bold())
                                    .foregroundColor(.white)
                                Spacer()
                                Button { currentMonthOffset += 1 } label: {
                                    Image(systemName: "chevron.right.circle.fill")
                                        .foregroundColor(.red)
                                        .font(.system(size: 20))
                                }
                            }
                            .padding(.horizontal)

                            HStack {
                                ForEach(days, id: \.self) { day in
                                    Text(day)
                                        .font(.caption2)
                                        .frame(maxWidth: .infinity)
                                        .foregroundColor(.white.opacity(0.8))
                                }
                            }

                            let dates = generateMonthDays(for: displayMonth)

                            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 6) {
                                ForEach(Array(dates.enumerated()), id: \.offset) { _, date in
                                    if let date = date {
                                        let isSelected = calendar.isDate(date, inSameDayAs: selectedDate)
                                        ZStack {
                                            if isSelected {
                                                Circle().stroke(Color.green, lineWidth: 2)
                                            }
                                            Text("\(calendar.component(.day, from: date))")
                                                .font(.subheadline)
                                                .foregroundColor(.white)
                                        }
                                        .frame(height: 32)
                                        .contentShape(Circle())
                                        .onTapGesture { selectedDate = date }
                                    } else {
                                        Text("").frame(height: 32)
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 6)
                        .background(Color.white.opacity(0.08))
                        .cornerRadius(16)

                        // 🔹 VREME
                        HStack {
                            Image(systemName: "clock.fill")
                                .foregroundColor(.white.opacity(0.7))
                            DatePicker("", selection: $time, displayedComponents: .hourAndMinute)
                                .labelsHidden()
                                .tint(.green)
                        }
                        .padding(.horizontal)
                        .padding(.vertical, 8)
                        .background(Color.white.opacity(0.12))
                        .cornerRadius(10)
                        .padding(.horizontal, 20)

                        // 🔹 OPIS
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Opis")
                                .foregroundColor(.white.opacity(0.7))
                                .font(.caption)
                            ZStack(alignment: .topLeading) {
                                if description.isEmpty {
                                    Text("Unesi opis događaja...")
                                        .foregroundColor(.white.opacity(0.4))
                                        .padding(.leading, 8)
                                        .padding(.top, 8)
                                }
                                TextField("", text: $description, axis: .vertical)
                                    .lineLimit(4, reservesSpace: true)
                                    .padding(8)
                                    .foregroundColor(.white)
                                    .background(Color.white.opacity(0.12))
                                    .cornerRadius(10)
                            }
                        }
                        .padding(.horizontal, 20)

                        // 🔹 Sačuvaj događaj
                        Button { saveEvent() } label: {


                            HStack {
                                Image(systemName: "checkmark.circle.fill")
                                Text("Sačuvaj događaj")
                                    .fontWeight(.semibold)
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(
                                LinearGradient(
                                    colors: [
                                        Color(red: 0.22, green: 0.55, blue: 0.35),
                                        Color(red: 0.14, green: 0.38, blue: 0.25)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .cornerRadius(12)
                            .foregroundColor(.white)
                            .shadow(color: .black.opacity(0.3), radius: 6, y: 3)
                            .padding(.horizontal, 40)
                        }
                        .padding(.top, 10)
                        .padding(.bottom, 40)
                    }
                }

                if isSaving { loadingOverlay }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Zatvori") { dismiss() }
                        .foregroundColor(.white)
                }
            }
            .navigationBarBackButtonHidden(true)
            .task { await loadGroups() }
        }
    }

    /// MARK: ✅ Firestore Upis (solo ili grupni event)
    private func saveEvent() {
        guard let userId = authVM.user?.id else { return }
        guard !title.isEmpty else { return }

        isSaving = true

        // ✅ Kombinuj datum i vreme
        let calendar = Calendar.current
        let dateComponents = calendar.dateComponents([.year, .month, .day], from: selectedDate)
        let timeComponents = calendar.dateComponents([.hour, .minute], from: time)

        var finalComponents = DateComponents()
        finalComponents.year = dateComponents.year
        finalComponents.month = dateComponents.month
        finalComponents.day = dateComponents.day
        finalComponents.hour = timeComponents.hour
        finalComponents.minute = timeComponents.minute

        let finalDate = calendar.date(from: finalComponents) ?? selectedDate

        let timeString = String(
            format: "%02d:%02d",
            timeComponents.hour ?? 0,
            timeComponents.minute ?? 0
        )

        Task {
            do {
                if selectedGroupId.isEmpty {
                    let dto = EventDTO(
                        groupId: "solo",
                        title: title,
                        performer: performer,
                        place: place,
                        venue: venue,
                        date: finalDate,
                        time: timeString, // ✅
                        description: description,
                        createdBy: userId
                    )
                    try await EventService().addSoloEvent(dto)

                } else {
                    let dto = EventDTO(
                        groupId: selectedGroupId,
                        title: title,
                        performer: performer,
                        place: place,
                        venue: venue,
                        date: finalDate,
                        time: timeString, // ✅
                        description: description,
                        createdBy: userId
                    )
                    try await EventService().addEvent(dto)
                }


                DispatchQueue.main.async {
                    isSaving = false
                    dismiss()
                    NotificationCenter.default.post(name: .refreshGroups, object: nil)
                }

            } catch {
                print("❌ Greška pri snimanju eventa:", error.localizedDescription)
                DispatchQueue.main.async { isSaving = false }
            }
        }
    } // ✅ zatvara saveEvent()

    

    

    private func loadGroups() async {
        guard let userId = authVM.user?.id else { return }
        do {
            let list = try await GroupService().userGroups(userId: userId)
            self.groups = list
        } catch {
            print("❌ Greška prilikom učitavanja grupa:", error.localizedDescription)
        }
    } // ✅ i ova zagrada je falila

    // ----------------------------------------------------------------

    private var loadingOverlay: some View {
        ZStack {
            Color.black.opacity(0.4).ignoresSafeArea()
            VStack(spacing: 10) {
                ProgressView().tint(.white)
                Text("Čuvanje...").foregroundColor(.white)
            }
            .padding(20)
            .background(Color.black.opacity(0.6))
            .cornerRadius(16)
        }
    }

    private func generateMonthDays(for date: Date) -> [Date?] {
        var result: [Date?] = []
        let range = calendar.range(of: .day, in: .month, for: date)!
        let comps = calendar.dateComponents([.year, .month], from: date)
        let firstDay = calendar.date(from: comps)!
        var firstW = calendar.component(.weekday, from: firstDay)
        firstW = firstW == 1 ? 7 : firstW - 1
        result += Array(repeating: nil, count: firstW - 1)
        for d in range {
            result.append(calendar.date(byAdding: .day, value: d - 1, to: firstDay))
        }
        while result.count % 7 != 0 { result.append(nil) }
        return result
    }
}

// MARK: - CompactField
struct CompactField: View {
    @Binding var text: String
    let placeholder: String

    var body: some View {
        ZStack(alignment: .leading) {
            if text.isEmpty {
                Text(placeholder)
                    .foregroundColor(.white.opacity(0.4))
                    .padding(.leading, 8)
            }
            TextField("", text: $text)
                .padding(8)
                .foregroundColor(.white)
                .background(Color.white.opacity(0.12))
                .cornerRadius(8)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.words)
        }
    }
}
