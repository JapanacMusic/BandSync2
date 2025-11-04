import Foundation

struct AppUser: Identifiable, Codable, Equatable {
    var id: String
    var email: String
    var displayName: String
    
    init(id: String, email: String, displayName: String) {
        self.id = id
        self.email = email
        self.displayName = displayName
    }
    
    static var empty: AppUser {
        return AppUser(id: "", email: "", displayName: "")
    }
}
