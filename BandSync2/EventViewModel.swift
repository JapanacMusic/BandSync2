import Foundation
import FirebaseFirestore
import FirebaseAuth

@MainActor
class EventViewModel: ObservableObject {
    @Published var events: [EventModel] = []
    
    private let db = Firestore.firestore()
    private let eventService = EventService()
    private let groupService = GroupService()
    private var regs: [ListenerRegistration] = []
    
    // ✅ Startuj slušanje za datog user-a (njegove grupe)
    func start(userId: String) {
        Task {
            // Prekini stare listenere
            regs.forEach { $0.remove() }
            regs.removeAll()
            
            // Uzmi grupe u kojima je user član
            let groups = try await groupService.userGroups(userId: userId)
            let groupIds = groups.map { $0.id }
            
            // Ako nema grupa — nema ni evenata
            guard !groupIds.isEmpty else {
                self.events = []
                return
            }
            
            // Slušaj sve grupe i spajaj rezultate
            self.regs = eventService.listenUserGroupsEvents(groupIds: groupIds) { [weak self] list in
                guard let self else { return }
                self.events = list.map {
                    EventModel(
                        id: $0.id,
                        groupId: $0.groupId,
                        title: $0.title,
                        performer: $0.performer,
                        place: $0.place,
                        venue: $0.venue,
                        date: $0.date,
                        time: $0.time,
                        description: $0.description,
                        status: $0.status,
                        createdBy: $0.createdBy
                    )
                }
            }
        }
    }
    
    deinit {
        regs.forEach { $0.remove() }
    }
    
    // 🔎 Filter za kalendar
    func events(for date: Date) -> [EventModel] {
        let cal = Calendar.current
        return events.filter { cal.isDate($0.date, inSameDayAs: date) }
    }
    
    func hasEvent(on date: Date) -> Bool {
        let cal = Calendar.current
        return events.contains { cal.isDate($0.date, inSameDayAs: date) }
    }
    
    func statusColor(for date: Date) -> String {
        let day = events(for: date)
        if day.contains(where: { $0.status == "cancelled" }) { return "red" }
        if !day.isEmpty { return "green" }
        return "none"
    }
}
