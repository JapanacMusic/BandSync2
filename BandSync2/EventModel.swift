import Foundation
import FirebaseFirestore

struct EventModel: Identifiable, Codable {
    var id: String
    var groupId: String          // ✅ NOVO
    var title: String
    var performer: String
    var place: String
    var venue: String
    var date: Date
    var time: String?
    var description: String
    var status: String           // "active" ili "cancelled"
    var createdBy: String
    
    init(
        id: String = UUID().uuidString,
        groupId: String,
        title: String,
        performer: String,
        place: String,
        venue: String,
        date: Date,
        time: String? = nil,
        description: String = "",
        status: String = "active",
        createdBy: String
    ) {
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
    
    init?(groupId: String, document: DocumentSnapshot) {
        guard let data = document.data() else { return nil }
        self.id = document.documentID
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
}
