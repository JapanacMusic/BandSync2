import FirebaseFirestore

final class GroupService {
    private let db = Firestore.firestore()
    
    func createGroup(_ group: GroupModel) async throws {
        let data: [String: Any] = [
            "name": group.name,
            "description": group.description,
            "members": group.members,
            "colorHex": group.colorHex ?? "#006633" // ✅ fallback (zeleko tamna)
        ]
        
        try await db.collection("groups")
            .document(group.id)
            .setData(data)
    }
    
    func updateColor(groupId: String, hex: String) async {
        do {
            try await db.collection("groups")
                .document(groupId)
                .updateData(["colorHex": hex])
        } catch {
            print("❌ Greska pri updatu boje grupe")
        }
    }
    
    func userGroups(userId: String) async throws -> [GroupModel] {
        let snap = try await db.collection("groups")
            .whereField("members", arrayContains: userId)
            .getDocuments()
        
        return snap.documents.compactMap { GroupModel(from: $0) }
    }
}
