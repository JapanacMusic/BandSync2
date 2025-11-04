import Foundation
import FirebaseFirestore

struct GroupModel: Identifiable, Codable {
    var id: String
    var name: String
    var description: String
    var members: [String] // lista userId
    var colorHex: String? // ✅ boja grupe

    init(id: String = UUID().uuidString,
         name: String,
         description: String,
         members: [String],
         colorHex: String? = nil) {
        self.id = id
        self.name = name
        self.description = description
        self.members = members
        self.colorHex = colorHex
    }
    
    init?(from document: DocumentSnapshot) {
        guard let data = document.data() else { return nil }
        id = document.documentID
        name = data["name"] as? String ?? ""
        description = data["description"] as? String ?? ""
        members = data["members"] as? [String] ?? []
        colorHex = data["colorHex"] as? String
    }
}
