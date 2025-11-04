import Foundation
import FirebaseFirestore

struct EventDTO {
    let id: String
    let groupId: String
    let title: String
    let performer: String
    let place: String
    let venue: String
    let date: Date
    let time: String?
    let description: String
    let status: String
    let createdBy: String
    
    init(id: String = UUID().uuidString,
         groupId: String,
         title: String,
         performer: String,
         place: String,
         venue: String,
         date: Date,
         time: String?,
         description: String,
         status: String = "active",
         createdBy: String) {
        self.id = id
        self.groupId = groupId
        self.title = title
        self.performer = performer
        self.place = place
        self.venue = venue
        self.date = date
        self.time = time
        self.description = description
        self.status = status
        self.createdBy = createdBy
    }
    
    init?(groupId: String, doc: DocumentSnapshot) {
        guard let data = doc.data() else { return nil }
        self.id = doc.documentID
        self.groupId = groupId
        self.title = data["title"] as? String ?? ""
        self.performer = data["performer"] as? String ?? ""
        self.place = data["place"] as? String ?? ""
        self.venue = data["venue"] as? String ?? ""
        self.date = (data["date"] as? Timestamp)?.dateValue() ?? Date()
        self.time = data["time"] as? String
        self.description = data["description"] as? String ?? ""
        self.status = data["status"] as? String ?? "active"
        self.createdBy = data["createdBy"] as? String ?? ""
    }
    
    var asDoc: [String: Any] {
        var d: [String: Any] = [
            "title": title,
            "performer": performer,
            "place": place,
            "venue": venue,
            "date": Timestamp(date: date),
            "description": description,
            "status": status,
            "createdBy": createdBy,
            "groupId": groupId
        ]
        if let time { d["time"] = time }
        return d
    }
}

final class EventService {
    private let db = Firestore.firestore()
    
    private func col(for groupId: String) -> CollectionReference {
        db.collection("groups").document(groupId).collection("events")
    }
    
    func addEvent(_ e: EventDTO) async throws {
        try await col(for: e.groupId).document(e.id).setData(e.asDoc)
    }
    
    func listenUserGroupsEvents(groupIds: [String],
                                onChange: @escaping ([EventDTO]) -> Void) -> [ListenerRegistration] {
        var regs: [ListenerRegistration] = []
        let group = DispatchGroup()
        var buffer: [EventDTO] = []
        let lock = NSLock()
        
        for gid in groupIds {
            let reg = col(for: gid)
                .order(by: "date", descending: false)
                .addSnapshotListener { snap, _ in
                    group.enter()
                    defer { group.leave() }
                    let items = snap?.documents.compactMap { EventDTO(groupId: gid, doc: $0) } ?? []
                    lock.lock()
                    buffer.removeAll(where: { $0.groupId == gid })
                    buffer.append(contentsOf: items)
                    lock.unlock()
                    DispatchQueue.main.async {
                        onChange(buffer.sorted(by: { $0.date < $1.date }))
                    }
                }
            regs.append(reg)
        }
        return regs
    }

    // ✅ Solo event ide u /events
    func addSoloEvent(_ e: EventDTO) async throws {
        try await self.db.collection("events").document(e.id).setData(e.asDoc)
    }
}
