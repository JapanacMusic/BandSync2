import SwiftUI

struct UpcomingEventsListView: View {
    @ObservedObject var eventVM: EventViewModel
    @Environment(\.dismiss) private var dismiss

    // 📱 Dinamički faktor veličine fonta prema visini ekrana
    private var fontScale: CGFloat {
        let height = UIScreen.main.bounds.height
        if height < 700 { return 0.9 }   // manji ekrani (SE, mini)
        if height < 850 { return 1.0 }   // standardni modeli
        return 1.1                       // veći modeli (Pro Max)
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // 🔹 Pozadina
                LinearGradient(
                    gradient: Gradient(colors: [
                        Color(red: 8/255, green: 29/255, blue: 21/255),
                        Color(red: 39/255, green: 71/255, blue: 53/255)
                    ]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                VStack(spacing: 0) {
                    // 🔹 Naslov “Predstojeći eventi”
                    Text("🎵 Predstojeći eventi")
                        .font(.system(size: 22 * fontScale, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.top, 4)
                        .padding(.bottom, 6)
                        .shadow(color: .black.opacity(0.6), radius: 2, y: 1)

                    // 🔹 Gornjih 2/3 ekrana – Predstojeći eventi
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 16 * fontScale) {
                            EventSectionView(
                                title: "",
                                events: eventVM.events
                                    .filter { $0.date >= Calendar.current.startOfDay(for: Date()) }
                                    .sorted(by: { $0.date < $1.date }),
                                colorMode: .future,
                                fontScale: fontScale
                            )
                        }
                        .padding(.vertical, 10)
                    }
                    .frame(height: geo.size.height * 0.66)

                    Divider()
                        .background(Color.white.opacity(0.3))
                        .padding(.vertical, 4)

                    // 🔸 Donjih 1/3 ekrana – Završeni eventi
                    VStack(spacing: 0) {
                        // ⏳ Fiksni naslov koji ostaje na mestu
                        Text("⏳ Završeni eventi")
                            .font(.system(size: 20 * fontScale, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.top, 6)
                            .padding(.bottom, 8)
                            .shadow(color: .black.opacity(0.6), radius: 2, y: 1)

                        // 👇 Scroll se odnosi SAMO na listu evenata ispod
                        ScrollView(showsIndicators: false) {
                            VStack(alignment: .leading, spacing: 16 * fontScale) {
                                EventSectionView(
                                    title: "", // naslov sad ne treba unutar sekcije
                                    events: eventVM.events
                                        .filter { $0.date < Calendar.current.startOfDay(for: Date()) }
                                        .sorted(by: { $0.date > $1.date }),
                                    colorMode: .past,
                                    fontScale: fontScale
                                )
                            }
                            .padding(.vertical, 8)
                        }
                        .frame(height: geo.size.height * 0.30) // skrol samo za listu
                    }
                }
                .offset(y: -geo.size.height * 0.000)
            }
            .navigationBarTitle("Svi eventi", displayMode: .inline)
            .navigationBarItems(leading: EmptyView())
            .tint(.white)
            .toolbarBackground(Color.clear, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .foregroundColor(.white)
        }
    }
}

// MARK: - Sekcija (naslov + lista kartica)
struct EventSectionView: View {
    let title: String
    let events: [EventModel]
    let colorMode: EventCard.ColorMode
    let fontScale: CGFloat

    var body: some View {
        VStack(alignment: .leading, spacing: 12 * fontScale) {
            if !title.isEmpty {
                Text(title)
                    .font(.system(size: 20 * fontScale, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal)
            }

            if events.isEmpty {
                Text("Nema događaja.")
                    .foregroundColor(.white.opacity(0.7))
                    .font(.system(size: 14 * fontScale))
                    .padding(.horizontal)
            } else {
                ForEach(events) { event in
                    EventCard(event: event, colorMode: colorMode, fontScale: fontScale)
                        .padding(.horizontal)
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                }
            }
        }
    }
}

// MARK: - Kartica za event
struct EventCard: View {
    let event: EventModel
    let colorMode: ColorMode
    let fontScale: CGFloat

    enum ColorMode {
        case future
        case past
    }

    private var isCancelled: Bool {
        event.status.lowercased() == "cancelled"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6 * fontScale) {
            HStack {
                Text(event.title)
                    .font(.system(size: 17 * fontScale, weight: .semibold))
                    .foregroundColor(.white)
                Spacer()
                Text(event.date.formatted(date: .abbreviated, time: .shortened))
                    .font(.system(size: 14 * fontScale))
                    .foregroundColor(.white.opacity(0.85))
            }

            if !event.performer.isEmpty {
                Text("🎤 Izvođač: \(event.performer)")
                    .font(.system(size: 14 * fontScale))
                    .foregroundColor(.white.opacity(0.9))
            }

            if !event.place.isEmpty {
                Text("📍 Mesto: \(event.place)")
                    .font(.system(size: 14 * fontScale))
                    .foregroundColor(.white.opacity(0.9))
            }

            if !event.venue.isEmpty {
                Text("🏛 Objekat: \(event.venue)")
                    .font(.system(size: 14 * fontScale))
                    .foregroundColor(.white.opacity(0.9))
            }

            if !event.description.isEmpty {
                Text(event.description)
                    .font(.system(size: 13 * fontScale))
                    .foregroundColor(.white.opacity(0.85))
                    .padding(.top, 3 * fontScale)
            }
        }
        .padding()
        .background(cardGradient)
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.3), radius: 5, y: 3)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(borderColor, lineWidth: 1.5)
        )
        .animation(.spring(), value: event.status)
    }

    // MARK: - Boje kartica
    private var cardGradient: LinearGradient {
        switch colorMode {
        case .future:
            if isCancelled {
                return LinearGradient(
                    colors: [Color.red.opacity(0.75), Color.red.opacity(0.55)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            } else {
                return LinearGradient(
                    colors: [Color(red: 0.20, green: 0.55, blue: 0.35),
                             Color(red: 0.14, green: 0.40, blue: 0.25)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        case .past:
            return LinearGradient(
                colors: [Color.yellow.opacity(0.6), Color.orange.opacity(0.5)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    private var borderColor: Color {
        switch colorMode {
        case .future:
            return isCancelled ? Color.red.opacity(0.8) : Color.green.opacity(0.7)
        case .past:
            return Color.yellow.opacity(0.8)
        }
    }
}
