import SwiftUI
import FirebaseFirestore

struct HomeView: View {
    @EnvironmentObject var authVM: AuthViewModel
    private let days = ["Pon","Uto","Sre","Čet","Pet","Sub","Ned"]
    @State private var currentMonthOffset = 0
    @State private var selectedDate: Date? = nil
    private let calendar = Calendar(identifier: .gregorian)

    @GestureState private var dragOffset: CGFloat = 0
    @State private var settleOffset: CGFloat = 0
    @State private var swipeDir: Int = 0

    @State private var notifications: [String] = [
        "🎤 Event večeras u 21:00 — pripremi se!",
        "📌 Nova grupa je uspešno dodata!",
        "⚠️ Promena termina — proveri kalendar!"
    ]

    @State private var currentA: Int = 0
    @State private var currentB: Int = 1
    @State private var offsetA: CGFloat = 0
    @State private var offsetB: CGFloat = 0
    @State private var widthA: CGFloat = 0
    @State private var widthB: CGFloat = 0
    @State private var tickerStarted: Bool = false
    private let pxPerSecond: CGFloat = 40
    private let overlapFactor: CGFloat = 0.50
    
    // ▼▼▼ DODATO: kontrola meseca i filter ▼▼▼
    enum EventFilter: Hashable { case all, solo, group(String) }
    @State private var selectedFilter: EventFilter = .all
    @State private var monthYOffset: CGFloat = -15
    @State private var monthFontScale: CGFloat = 0.70
    // ▲▲▲ KRAJ dodatka

    private var displayMonth: Date {
        calendar.date(byAdding: .month, value: currentMonthOffset, to: Date()) ?? Date()
    }

    private let dayKeyFormatter: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = .current
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    struct CalendarEventLite: Identifiable {
        let id: String
        let title: String
        let performer: String?
        let place: String?
        let venue: String?
        let description: String?
        let date: Date
        let status: String
        let groupId: String?
        let groupName: String?
        let groupColorHex: String?
    }

    struct GroupInfo {
        let name: String
        let colorHex: String
    }

    @State private var eventsByDay: [String: [CalendarEventLite]] = [:]

    // ✅ Filtriranje današnjih eventa po selekciji iz pickera
    private func filteredEvents(_ events: [CalendarEventLite]) -> [CalendarEventLite] {
        switch selectedFilter {
        case .all:
            return events
        case .solo:
            return events.filter { $0.groupId == nil || $0.groupId == "" }
        case .group(let gid):
            return events.filter { $0.groupId == gid }
        }
    }

    @State private var groupsMap: [String: GroupInfo] = [:]

    @State private var showDaySheet = false
    @State private var sheetDate: Date? = nil

    @State private var showAddGroup = false
    @State private var pickerRefreshID = UUID()

    var body: some View {
        NavigationStack {
            ZStack {
                let screenSize = UIScreen.main.nativeBounds
                let scale = UIScreen.main.nativeScale
                let fullWidth = screenSize.width / scale
                let fullHeight = screenSize.height / scale

                Image("imageBackground")
                    .resizable()
                    .interpolation(.high)
                    .frame(width: fullWidth, height: fullHeight)
                    .scaledToFill()
                    .ignoresSafeArea()

                // Gornji tasteri
                ZStack {
                    HStack(spacing: fullWidth * 0.03) {
                        Button(action: { showAddGroup = true }) {
                            HStack(spacing: fullWidth * 0.01) {
                                Image(systemName: "person.3.fill")
                                Text("Add Group")
                            }
                            .font(.system(size: fullHeight * 0.019, weight: .medium))
                            .padding(.horizontal, fullWidth * 0.010)
                            .padding(.vertical, fullHeight * 0.008)
                            .background(LinearGradient(colors: [
                                Color(red: 0.33, green: 0.78, blue: 0.52),
                                Color(red: 0.11, green: 0.32, blue: 0.22)
                            ], startPoint: .top, endPoint: .bottom))
                            .cornerRadius(fullWidth * 0.025)
                            .foregroundColor(.white)
                        }
                        .sheet(isPresented: $showAddGroup) {
                            GroupCreationView().environmentObject(authVM)
                        }

                        Spacer()

                        Image(systemName: "house.fill")
                            .font(.system(size: fullHeight * 0.024, weight: .bold))
                            .foregroundColor(.white)

                        Spacer()

                        NavigationLink(
                            destination: EventCreationView().environmentObject(authVM)
                        ) {
                            HStack(spacing: fullWidth * 0.01) {
                                Image(systemName: "calendar.badge.plus")
                                Text("Add Event")
                            }
                            .font(.system(size: fullHeight * 0.019, weight: .medium))
                            .padding(.horizontal, fullWidth * 0.028)
                            .padding(.vertical, fullHeight * 0.008)
                            .background(LinearGradient(colors: [
                                Color(red: 0.33, green: 0.78, blue: 0.52),
                                Color(red: 0.11, green: 0.32, blue: 0.22)
                            ], startPoint: .top, endPoint: .bottom))
                            .cornerRadius(fullWidth * 0.025)
                            .foregroundColor(.white)
                        }
                    }
                    .padding(.horizontal, fullWidth * 0.05)
                }
                .frame(width: fullWidth, height: fullHeight * 0.07)
                .position(x: fullWidth / 2, y: fullHeight * 0.08)

                marqueeBar(fullWidth: fullWidth, fullHeight: fullHeight)

                // Kalendar (2 bloka: current + neighbor; crveni “header” blok ostaje)
                ZStack {
                    calendarBlock(fullWidth, fullHeight)
                        .offset(x: -fullWidth * 0.010, y: -fullHeight * 0.005)
                        .opacity(0.80)

                    calendarBlock(fullWidth, fullHeight)

                    let next = calendar.date(byAdding: .month, value: 1, to: displayMonth)!
                    let prev = calendar.date(byAdding: .month, value: -1, to: displayMonth)!
                    let neighbor = (dragOffset < 0 || swipeDir == 1) ? next : prev

                    let corner = RoundedRectangle(cornerRadius: fullWidth * 0.05)

                    ZStack {
                        VStack(spacing: fullHeight * 0.02) {
                            Picker("", selection: $selectedFilter) {
                                Text("Svi Eventi").tag(EventFilter.all)
                                Text("Solo Eventi").tag(EventFilter.solo)
                                ForEach(groupsMap.keys.sorted(), id: \.self) { gid in
                                    Text(groupsMap[gid]?.name ?? "Grupa")
                                        .tag(EventFilter.group(gid))
                                }
                            }
                            .pickerStyle(.menu)
                            .tint(.white)
                            .id(pickerRefreshID)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .offset(y: monthYOffset + 10)

                            monthHeader(displayMonth, fullHeight * monthFontScale)
                                .offset(y: monthYOffset)

                            calendarGrid(displayMonth, fullWidth, fullHeight)
                        }
                        .frame(width: fullWidth * 0.82)
                        .offset(x: dragOffset + settleOffset)

                        VStack(spacing: fullHeight * 0.02) {
                            monthHeader(neighbor, fullHeight * monthFontScale)
                                .offset(y: monthYOffset)
                            calendarGrid(neighbor, fullWidth, fullHeight)
                        }
                        .frame(width: fullWidth * 0.82)
                        .offset(x: dragOffset + settleOffset +
                                ((dragOffset < 0 || swipeDir == 1) ? fullWidth : -fullWidth))
                    }
                    .clipShape(corner)
                }
                .frame(width: fullWidth * 0.9, height: fullHeight * 0.45)
                .position(x: fullWidth / 2, y: fullHeight * 0.40)
                .gesture(
                    DragGesture()
                        .updating($dragOffset) { v, state, _ in
                            state = v.translation.width
                            swipeDir = v.translation.width < 0 ? 1 : -1
                        }
                        .onEnded { v in
                            let t = v.translation.width
                            let threshold = fullWidth * 0.25
                            if t < -threshold {
                                swipeDir = 1
                                withAnimation(.easeOut(duration: 0.28)) { settleOffset = -fullWidth }
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) {
                                    currentMonthOffset += 1
                                    settleOffset = 0
                                    swipeDir = 0
                                }
                            } else if t > threshold {
                                swipeDir = -1
                                withAnimation(.easeOut(duration: 0.28)) { settleOffset = fullWidth }
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) {
                                    currentMonthOffset -= 1
                                    settleOffset = 0
                                    swipeDir = 0
                                }
                            } else {
                                withAnimation(.easeOut(duration: 0.22)) { settleOffset = 0 }
                                swipeDir = 0
                            }
                        }
                )

                // 3 kartice (pozicija i proporcije ne diram)
                card1(fullWidth, fullHeight)
                card2(fullWidth, fullHeight)
                card3(fullWidth, fullHeight)
            }
            .onAppear {
                Task { await fetchCalendarData() }
            }
            .onReceive(NotificationCenter.default.publisher(for: .refreshGroups)) { _ in
                Task { await fetchCalendarData() }
            }
            .onChange(of: selectedFilter) { _ in
                showDaySheet = false
            }
            .sheet(isPresented: $showDaySheet) {
                if let sheetDate = sheetDate {
                    let key = dayKeyFormatter.string(from: sheetDate)
                    let list = filteredEvents(eventsByDay[key] ?? [])
                    EventDaySheet(date: sheetDate, events: list, onToggle: { e in
                        toggleCancel(e)
                        
                    })
                }
            }
        }
    }

    // MARK: - Marquee
    private func marqueeBar(fullWidth: CGFloat, fullHeight: CGFloat) -> some View {
        GeometryReader { geo in
            let trackWidth = geo.size.width
            ZStack {
                LinearGradient(colors: [
                    Color(red: 0.12, green: 0.35, blue: 0.22),
                    Color(red: 0.06, green: 0.20, blue: 0.14)
                ], startPoint: .leading, endPoint: .trailing)
                .clipShape(RoundedRectangle(cornerRadius: fullHeight * 0.018))

                ZStack {
                    if !notifications.isEmpty {
                        Text(notifications[currentA % notifications.count])
                            .foregroundColor(.white.opacity(0.95))
                            .font(.system(size: fullHeight * 0.018, weight: .semibold))
                            .fixedSize()
                            .offset(x: offsetA)
                            .background(
                                GeometryReader { g in
                                    Color.clear.onAppear { widthA = g.size.width }
                                }
                            )
                    }

                    if notifications.count > 1 {
                        Text(notifications[currentB % notifications.count])
                            .foregroundColor(.white.opacity(0.95))
                            .font(.system(size: fullHeight * 0.018, weight: .semibold))
                            .fixedSize()
                            .offset(x: offsetB)
                            .background(
                                GeometryReader { g in
                                    Color.clear.onAppear { widthB = g.size.width }
                                }
                            )
                    }
                }
                .mask(RoundedRectangle(cornerRadius: fullHeight * 0.018))
            }
            .onAppear {
                if !tickerStarted, !notifications.isEmpty {
                    tickerStarted = true
                    offsetA = trackWidth
                    offsetB = trackWidth
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.02) {
                        launchA(trackWidth: trackWidth)
                    }
                }
            }
        }
        .frame(width: fullWidth * 0.92, height: fullHeight * 0.045)
        .position(x: fullWidth / 2, y: fullHeight * 0.14)
    }
    
    private func launchA(trackWidth: CGFloat) {
        guard !notifications.isEmpty else { return }
        let distance = trackWidth + widthA
        let duration = Double(max(distance / pxPerSecond, 0.1))
        offsetA = trackWidth
        withAnimation(.linear(duration: duration)) { offsetA = -widthA }
        if notifications.count > 1 {
            DispatchQueue.main.asyncAfter(deadline: .now() + duration * overlapFactor) {
                currentB = (currentA + 1) % notifications.count
                offsetB = trackWidth
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.01) { launchB(trackWidth: trackWidth) }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + duration) {
                currentA = (currentB + 1) % notifications.count
            }
        }
    }

    private func launchB(trackWidth: CGFloat) {
        guard notifications.count > 1 else { return }
        let distance = trackWidth + widthB
        let duration = Double(max(distance / pxPerSecond, 0.1))
        withAnimation(.linear(duration: duration)) { offsetB = -widthB }
        DispatchQueue.main.asyncAfter(deadline: .now() + duration * overlapFactor) {
            offsetA = trackWidth
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.01) { launchA(trackWidth: trackWidth) }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + duration) {
            currentB = (currentA + 1) % notifications.count
        }
    }

    // MARK: - Kartice
    private func cardBackground(_ fullWidth: CGFloat, _ fullHeight: CGFloat) -> some View {
        LinearGradient(colors: [
            Color(red: 0.25, green: 0.62, blue: 0.41),
            Color(red: 0.08, green: 0.24, blue: 0.17)
        ], startPoint: .leading, endPoint: .trailing)
        .clipShape(RoundedRectangle(cornerRadius: fullWidth * 0.05))
        .shadow(color: .black.opacity(0.25),
                radius: fullWidth * 0.03,
                x: 0, y: fullHeight * 0.01)
    }
    
    private func cardIcon(_ fullHeight: CGFloat, _ systemName: String) -> some View {
        ZStack {
            Circle()
                .fill(Color.white.opacity(0.15))
                .frame(width: fullHeight * 0.045, height: fullHeight * 0.045)
            Image(systemName: systemName)
                .font(.system(size: fullHeight * 0.022, weight: .bold))
                .foregroundColor(.white)
        }
    }
    
    private func cardChevron(_ fullHeight: CGFloat) -> some View {
        Image(systemName: "chevron.right")
            .foregroundColor(.white.opacity(0.85))
            .font(.system(size: fullHeight * 0.024, weight: .bold))
    }

    private func card1(_ fullWidth: CGFloat, _ fullHeight: CGFloat) -> some View {
        ZStack(alignment: .leading) {
            cardBackground(fullWidth, fullHeight)
            VStack(alignment: .leading, spacing: fullHeight * 0.008) {
                HStack {
                    cardIcon(fullHeight, "calendar")
                    Text("Predstojeći Event")
                        .foregroundColor(.white)
                        .font(.system(size: fullHeight * 0.020, weight: .semibold))
                    Spacer()
                    cardChevron(fullHeight)
                }
                Text("Učitavanje događaja…")
                    .foregroundColor(.white.opacity(0.85))
                    .font(.system(size: fullHeight * 0.016, weight: .medium))
                    .padding(.leading, fullWidth * 0.13)
            }
            .padding(.horizontal, fullWidth * 0.04)
        }
        .frame(width: fullWidth * 0.90, height: fullHeight * 0.11)
        .position(x: fullWidth / 2, y: fullHeight * 0.69)
    }
    
    private func monthHeader(_ month: Date, _ fullHeight: CGFloat) -> some View {
        HStack {
            Spacer()
            Text(month.formatted(.dateTime.month(.wide).year()))
                .foregroundColor(.white)
                .font(.system(size: fullHeight * 0.035, weight: .bold))
            Spacer()
        }
    }

    // ✅ Kalendar — očišćeno dupliranje hasCancelled
    private func calendarGrid(_ month: Date, _ fullWidth: CGFloat, _ fullHeight: CGFloat) -> some View {
        let dates = generateMonthDays(for: month)
        let today = Date()
        
        return VStack(spacing: fullHeight * 0.012) {
            HStack {
                ForEach(days, id: \.self) { day in
                    Text(day)
                        .font(.system(size: fullHeight * 0.020, weight: .bold))
                        .foregroundColor(.black.opacity(0.3))
                        .frame(maxWidth: .infinity)
                }
            }
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7),
                      spacing: fullHeight * 0.012) {
                ForEach(dates.indices, id: \.self) { i in
                    if let date = dates[i] {
                        let isToday = calendar.isDate(date, inSameDayAs: today)
                        let isSel = selectedDate.map { calendar.isDate(date, inSameDayAs: $0) } ?? false
                        
                        let key = dayKeyFormatter.string(from: calendar.startOfDay(for: date))
                        let dayEvents = filteredEvents(eventsByDay[key] ?? [])

                        let hasActive = dayEvents.contains { $0.status.lowercased() == "active" }
                        let hasCancelled = dayEvents.contains { $0.status.lowercased() == "cancelled" }

                        ZStack {
                            let groupColors: [Color] = dayEvents.compactMap { e in
                                if let gid = e.groupId,
                                   let info = groupsMap[gid] {
                                    return color(from: info.colorHex)
                                }
                                return nil
                            }

                            let circleSize = fullHeight * 0.043
                            let radius = circleSize * 0.42

                            if !groupColors.isEmpty {
                                let sliceAngle = 360.0 / Double(groupColors.count)

                                ForEach(groupColors.indices, id: \.self) { i in
                                    let start = sliceAngle * Double(i)
                                    let end = start + sliceAngle

                                    Path { path in
                                        path.addArc(
                                            center: CGPoint(x: circleSize/2, y: circleSize/2),
                                            radius: radius,
                                            startAngle: Angle(degrees: start - 90),
                                            endAngle: Angle(degrees: end - 90),
                                            clockwise: false
                                        )
                                    }
                                    .stroke(groupColors[i], lineWidth: fullWidth * 0.008)
                                    .frame(width: circleSize, height: circleSize)
                                }
                            }

                            if hasActive {
                                Circle()
                                    .stroke(Color.green, lineWidth: fullWidth * 0.006)
                                    .frame(width: circleSize, height: circleSize)
                            }

                            if hasCancelled {
                                Circle()
                                    .stroke(Color.red.opacity(0.4), lineWidth: fullWidth * 0.005)
                                    .frame(width: circleSize, height: circleSize)
                                
                                Image(systemName: "xmark.circle.fill")
                                    .font(.system(size: circleSize * 0.25))
                                    .foregroundColor(.red.opacity(0.75))
                                    .offset(x: circleSize * 0.22, y: -circleSize * 0.22)
                                    .allowsHitTesting(false)
                            }

                            Text("\(calendar.component(.day, from: date))")
                                .foregroundColor(.black)
                                .font(.system(size: fullHeight * 0.017, weight: .bold))

                            // (Opcionalno) možete vizuelno naglasiti današnji dan:
                            if isToday {
                                Circle()
                                    .stroke(Color.black.opacity(0.08), lineWidth: 1)
                                    .frame(width: circleSize * 1.08, height: circleSize * 1.08)
                            }
                        }
                        .frame(height: fullHeight * 0.045)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            selectedDate = date
                            sheetDate = date
                            showDaySheet = true
                        }

                    } else {
                        Color.clear.frame(height: fullHeight * 0.045)
                    }
                }
            }
        }
        .padding(.bottom, fullHeight * 0.015)
    }

    private func card2(_ fullWidth: CGFloat, _ fullHeight: CGFloat) -> some View {
        ZStack(alignment: .leading) {
            cardBackground(fullWidth, fullHeight)
            HStack {
                cardIcon(fullHeight, "person.3.fill")
                Text("Moje Grupe")
                    .foregroundColor(.white)
                    .font(.system(size: fullHeight * 0.020, weight: .semibold))
                Spacer()
                cardChevron(fullHeight)
            }
            .padding(.horizontal, fullWidth * 0.04)
        }
        .frame(width: fullWidth * 0.90, height: fullHeight * 0.09)
        .position(x: fullWidth / 2, y: fullHeight * 0.795)
    }

    private func card3(_ fullWidth: CGFloat, _ fullHeight: CGFloat) -> some View {
        ZStack {
            cardBackground(fullWidth, fullHeight)
            HStack {
                HStack(spacing: fullWidth * 0.02) {
                    Image(systemName: "person.crop.circle.fill")
                        .font(.system(size: fullHeight * 0.03))
                        .foregroundColor(.white)
                    Text("Profil")
                        .foregroundColor(.white)
                        .font(.system(size: fullHeight * 0.022, weight: .semibold))
                }
                Spacer()
                Text("Japanac")
                    .foregroundColor(.white.opacity(0.90))
                    .font(.system(size: fullHeight * 0.020))
                cardChevron(fullHeight)
            }
            .padding(.horizontal, fullWidth * 0.06)
        }
        .frame(width: fullWidth * 0.90, height: fullHeight * 0.09)
        .position(x: fullWidth / 2, y: fullHeight * 0.89)
    }

    private func calendarBlock(_ fullWidth: CGFloat, _ fullHeight: CGFloat) -> some View {
        VStack(spacing: 0) {
            LinearGradient(colors: [
                Color(red: 0.85, green: 0.0, blue: 0.05),
                Color(red: 0.75, green: 0.1, blue: 0.1)
            ], startPoint: .topLeading, endPoint: .bottomTrailing)
            .frame(height: fullHeight * 0.08)

            LinearGradient(colors: [Color.white, Color.white.opacity(0.88)],
                           startPoint: .top, endPoint: .bottom)
        }
        .clipShape(RoundedRectangle(cornerRadius: fullWidth * 0.05))
        .shadow(color: .black.opacity(0.28),
                radius: fullWidth * 0.03,
                x: 0, y: fullHeight * 0.01)
    }

    private func generateMonthDays(for date: Date) -> [Date?] {
        var result: [Date?] = []
        let range = calendar.range(of: .day, in: .month, for: date)!
        let comps = calendar.dateComponents([.year, .month], from: date)
        let firstOfMonth = calendar.date(from: comps)!
        var firstW = calendar.component(.weekday, from: firstOfMonth)
        firstW = firstW == 1 ? 7 : firstW - 1
        result += Array(repeating: nil, count: firstW - 1)
        for d in range {
            result.append(calendar.date(byAdding: .day, value: d - 1, to: firstOfMonth))
        }
        while result.count % 7 != 0 { result.append(nil) }
        return result
    }

    // MARK: - Status helpers (cancel/restore)
    private func setStatus(for e: CalendarEventLite, to newStatus: String) async {
        let db = Firestore.firestore()
        let gid = e.groupId ?? ""
        
        let ref: DocumentReference =
            gid == "solo"
            ? db.collection("events")
                .document(e.id)
            : db.collection("groups")
                .document(gid)
                .collection("events")
                .document(e.id)
        
        do {
            try await ref.updateData(["status": newStatus])

            let key = dayKeyFormatter.string(from: calendar.startOfDay(for: e.date))
            await MainActor.run {
                if var arr = eventsByDay[key] {
                    if let idx = arr.firstIndex(where: { $0.id == e.id }) {
                        arr[idx] = CalendarEventLite(
                            id: e.id,
                            title: e.title,
                            performer: e.performer,
                            place: e.place,
                            venue: e.venue,
                            description: e.description,
                            date: e.date,
                            status: newStatus,
                            groupId: e.groupId,
                            groupName: e.groupName,
                            groupColorHex: e.groupColorHex
                        )
                        eventsByDay[key] = arr
                    }
                }
            }

            // ✅ refresh da kalendar odmah vidi promenu
            Task { await fetchCalendarData() }

        } catch {
            print("❌ Update status error:", error.localizedDescription)
        }
    }


    private func toggleCancel(_ e: CalendarEventLite) {
        let target = (e.status.lowercased() == "cancelled") ? "active" : "cancelled"
        Task { await setStatus(for: e, to: target) }
    }

    private func fetchCalendarData() async {
        guard let userId = authVM.user?.id, !userId.isEmpty else {
            print("⏳ User ID not ready. Retrying...")
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                Task { await fetchCalendarData() }
            }
            return
        }
        let db = Firestore.firestore()

        do {
            let gSnap = try await db.collection("groups")
                .whereField("members", arrayContains: userId)
                .getDocuments()

            var localGroupsMap: [String : GroupInfo] = [:]

            let groupIds: [String] = gSnap.documents.compactMap { doc in
                let id = doc.documentID
                let name = doc.get("name") as? String ?? "Grupa"
                let hex = doc.get("colorHex") as? String ?? "#00A672"
                localGroupsMap[id] = GroupInfo(name: name, colorHex: hex)
                return id
            }

            let soloSnap = try await db.collection("events")
                .whereField("createdBy", isEqualTo: userId)
                .getDocuments()

            var allEvents: [CalendarEventLite] = []

            for d in soloSnap.documents {
                if let ts = d.get("date") as? Timestamp {
                    let date = ts.dateValue()
                    let title = d.get("title") as? String ?? "Event"
                    let status = (d.get("status") as? String ?? "active")
                    allEvents.append(.init(
                        id: d.documentID,
                        title: title,
                        performer: d.get("performer") as? String,
                        place: d.get("place") as? String,
                        venue: d.get("venue") as? String,
                        description: d.get("description") as? String,
                        date: date,
                        status: status,
                        groupId: nil,
                        groupName: nil,
                        groupColorHex: nil
                    ))
                }
            }

            for gid in groupIds {
                let eSnap = try await db.collection("groups")
                    .document(gid)
                    .collection("events")
                    .getDocuments()

                for d in eSnap.documents {
                    if let ts = d.get("date") as? Timestamp {
                        let date = ts.dateValue()
                        let title = d.get("title") as? String ?? "Event"
                        let status = (d.get("status") as? String ?? "active")
                        let ginfo = localGroupsMap[gid]

                        allEvents.append(.init(
                            id: d.documentID,
                            title: title,
                            performer: d.get("performer") as? String,
                            place: d.get("place") as? String,
                            venue: d.get("venue") as? String,
                            description: d.get("description") as? String,
                            date: date,
                            status: status,
                            groupId: gid,
                            groupName: ginfo?.name,
                            groupColorHex: ginfo?.colorHex
                        ))
                    }
                }
            }

            var grouped: [String: [CalendarEventLite]] = [:]
            for e in allEvents {
                let key = dayKeyFormatter.string(from: calendar.startOfDay(for: e.date))
                grouped[key, default: []].append(e)
            }

            await MainActor.run {
                self.groupsMap = localGroupsMap
                self.eventsByDay = grouped
                self.selectedFilter = .all
            }

        } catch {
            print("❌ Greška pri učitavanju eventa: \(error.localizedDescription)")
        }
    }
}

// MARK: - Pomoćne
private func color(from hex: String?) -> Color {
    guard let hex = hex else { return Color.green }
    var clean = hex.replacingOccurrences(of: "#", with: "")
    if clean.count == 3 {
        clean = clean.map { "\($0)\($0)" }.joined()
    }
    guard clean.count == 6,
          let rgb = UInt(clean, radix: 16) else { return Color.blue }
    
    return Color(
        red: Double((rgb >> 16) & 0xFF) / 255,
        green: Double((rgb >> 8) & 0xFF) / 255,
        blue: Double(rgb & 0xFF) / 255
    )
}

struct EventDaySheet: View {
    let date: Date
    let events: [HomeView.CalendarEventLite]
    let onToggle: (HomeView.CalendarEventLite) -> Void   // ✅ NOVO
    
    private let df: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "EEEE, dd.MM.yyyy."
        f.locale = Locale(identifier: "sr_RS")
        return f
    }()

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // ✅ Tamna BandSync2 pozadina (bez slike)
                LinearGradient(
                    colors: [
                        Color(red: 0.08, green: 0.24, blue: 0.17),
                        Color(red: 0.03, green: 0.12, blue: 0.08)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: geo.size.height * 0.02) {
                        
                        Text(df.string(from: date))
                            .foregroundColor(.white)
                            .font(.system(size: geo.size.height * 0.030, weight: .bold))
                            .padding(.top, geo.size.height * 0.02)
                        
                        ForEach(events) { e in
                            EventDayCard(event: e, geo: geo, onToggle: onToggle)
                                .frame(width: geo.size.width * 0.90)   // ✅ širina kao glavne kartice u HomeView-u
                                .padding(.horizontal, geo.size.width * 0.05)
                        }
                        
                        if events.isEmpty {
                            Text("Nema događaja za izabrani dan.")
                                .foregroundColor(.white.opacity(0.7))
                                .font(.system(size: geo.size.height * 0.022))
                                .padding(.top, geo.size.height * 0.05)
                        }

                        Spacer(minLength: geo.size.height * 0.05)
                    }
                    .frame(maxWidth: .infinity) // ✅ NE sužava sadržaj!
                }
            }
        }
    }
}

// ✅ Kartica u stilu kalendar-kartica + prsten u boji grupe
// ✅ Kartica u stilu kalendar-kartica + prsten u boji grupe
struct EventDayCard: View {
    let event: HomeView.CalendarEventLite
    let geo: GeometryProxy
    let onToggle: (HomeView.CalendarEventLite) -> Void
    
    @State private var showFullDescription = false
    @State private var descriptionHeight: CGFloat = .zero
    
    private var isCancelled: Bool {
        event.status.lowercased() == "cancelled"
    }
    
    private var hasDescription: Bool {
        !(event.description ?? "").isEmpty
    }
    
    var body: some View {
        ZStack {
            
            // ✅ Pozadina kartice
            LinearGradient(
                colors: [
                    Color(red: 0.25, green: 0.62, blue: 0.41),
                    Color(red: 0.08, green: 0.24, blue: 0.17)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .clipShape(RoundedRectangle(cornerRadius: geo.size.width * 0.04))
            
            VStack(spacing: geo.size.height * 0.015) {
                
                HStack(alignment: .top, spacing: geo.size.width * 0.04) {
                    
                    // ✅ Leva kolona
                    VStack(alignment: .leading, spacing: geo.size.height * 0.008) {
                        Text("🎵 \(event.title)")
                            .foregroundColor(.white)
                            .font(.system(size: geo.size.height * 0.022, weight: .bold))
                        
                        Text("🎤 \(event.performer ?? "Izvođač NIJE unet")")
                            .foregroundColor(.white.opacity(0.85))
                        
                        Text("📍 \(event.place ?? "Mesto NIJE uneto")")
                            .foregroundColor(.white.opacity(0.85))
                        
                        Text("🏛 \(event.venue ?? "Objekat NIJE unet")")
                            .foregroundColor(.white.opacity(0.85))
                        
                        Text("⏱ \(event.date.formatted(date: .omitted, time: .shortened))")
                            .foregroundColor(.white.opacity(0.85))
                        
                        Text("👤 \(event.groupName ?? "Solo")")
                            .foregroundColor(.white.opacity(0.9))
                    }
                    .frame(width: geo.size.width * 0.42, alignment: .leading)
                    
                    // ✅ Desna kolona
                    VStack(alignment: .leading, spacing: geo.size.height * 0.005) {
                        if hasDescription {
                            Text("📝 Opis:")
                                .foregroundColor(.white.opacity(0.95))
                                .font(.system(size: geo.size.height * 0.018, weight: .semibold))
                            
                            Text(event.description!)
                                .foregroundColor(.white.opacity(0.80))
                                .font(.system(size: geo.size.height * 0.017))
                                .lineLimit(showFullDescription ? nil : 3)
                                .lineLimit(showFullDescription ? nil : 3)
                                .fixedSize(horizontal: false, vertical: true)  // ✅ Ovo dozvoljava širenje visine
                                .layoutPriority(1)  // ✅ Ovo osigurava da opis dobije prostor prvi

                                .background(GeometryReader { g in
                                    Color.clear.onAppear {
                                        descriptionHeight = g.size.height
                                    }
                                })
                            
                            if descriptionHeight > geo.size.height * 0.06 {
                                Button {
                                    withAnimation(.easeInOut) {
                                        showFullDescription.toggle()
                                    }
                                } label: {
                                    Text(showFullDescription ? "Prikaži manje" : "Prikaži više")
                                        .foregroundColor(.white)
                                        .underline()
                                }
                            }
                        }
                    }
                    .frame(width: geo.size.width * 0.42, alignment: .leading)
                    
                    .opacity(hasDescription ? 1 : 0)
                }
                
                // ✅ Dugme samo za GROUP evente (solo nema dugme)
                HStack {
                    Spacer()
                    if event.groupId != nil {
                        Button(action: { onToggle(event) }) {
                            Text(isCancelled ? "Vrati" : "Otkaži")
                                .font(.system(size: geo.size.height * 0.017, weight: .bold))
                                .padding(.horizontal, geo.size.width * 0.03)
                                .padding(.vertical, geo.size.height * 0.007)
                                .background(
                                    (isCancelled ? Color.green.opacity(0.85) :
                                        Color.red.opacity(0.85))
                                    .clipShape(RoundedRectangle(
                                        cornerRadius: geo.size.width * 0.03
                                    ))
                                )
                        }
                        .foregroundColor(.white)
                    }
                }
            }
            .padding(.horizontal, geo.size.width * 0.045)
            .padding(.vertical, geo.size.height * 0.020)
        }
        .frame(width: geo.size.width * 0.90)
        .animation(.easeInOut, value: showFullDescription)
        
        // ✅ Prsten grupe
        .overlay(
            RoundedRectangle(cornerRadius: geo.size.width * 0.04)
                .stroke(getGroupColor(), lineWidth: geo.size.width * 0.009)
                .padding(.horizontal, -geo.size.width * 0.030)
        )
        
        // ✅ Otkazani watermark
        .overlay(
            Group {
                if isCancelled {
                    RoundedRectangle(cornerRadius: geo.size.width * 0.04)
                        .fill(Color.red.opacity(0.20))
                        .padding(.horizontal, -geo.size.width * 0.030)
                        .allowsHitTesting(false)

                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: geo.size.height * 0.130))
                        .foregroundColor(.red.opacity(0.65))
                        .rotationEffect(.degrees(-6))
                        .shadow(color: .black.opacity(0.25),
                                radius: geo.size.height * 0.012)
                        .frame(maxWidth: .infinity, maxHeight: .infinity,
                               alignment: hasDescription ? .center : .topTrailing)
                        .padding(.top, hasDescription ? 0 : geo.size.height * 0.01)
                        .padding(.trailing, geo.size.width * 0.03)
                        .allowsHitTesting(false)
                }
            }
        )
    }
    
    private func getGroupColor() -> Color {
        if let hex = event.groupColorHex {
            return color(from: hex)
        }
        return Color.white.opacity(0.35)
    }
}


#Preview {
    HomeView()
        .environmentObject(AuthViewModel())
}

// ✅ Notifikacija za refresh grupa
extension Notification.Name {
    static let refreshGroups = Notification.Name("refreshGroups")
}
