import Foundation
import FirebaseAuth
import FirebaseFirestore

@MainActor
class AuthViewModel: ObservableObject {
    @Published var user: AppUser? = nil
    private let db = Firestore.firestore()
    private var listenerHandle: AuthStateDidChangeListenerHandle?

    init() {
        listenToAuthChanges()
    }

    // 🔹 Praćenje logina i logauta u realnom vremenu
    private func listenToAuthChanges() {
        listenerHandle = Auth.auth().addStateDidChangeListener { [weak self] _, firebaseUser in
            guard let self = self else { return }

            if let firebaseUser = firebaseUser {
                Task {
                    await self.loadUser(uid: firebaseUser.uid)
                }
            } else {
                self.user = nil
            }
        }
    }

    // 🔹 Registracija novog korisnika
    func register(email: String, password: String, displayName: String) async throws {
        let result = try await Auth.auth().createUser(withEmail: email, password: password)
        let uid = result.user.uid
        let newUser = AppUser(id: uid, email: email, displayName: displayName)

        try await db.collection("users").document(uid).setData([
            "id": uid,
            "email": email,
            "displayName": displayName
        ])

        self.user = newUser
    }

    // 🔹 Prijava postojećeg korisnika
    func login(email: String, password: String) async throws {
        let result = try await Auth.auth().signIn(withEmail: email, password: password)
        await loadUser(uid: result.user.uid)
    }

    // 🔹 Odjava korisnika
    func logout() {
        do {
            try Auth.auth().signOut()
            self.user = nil
        } catch {
            print("Logout error: \(error.localizedDescription)")
        }
    }

    // 🔹 Učitavanje korisnika iz Firestore-a
    func loadUser(uid: String) async {
        do {
            let doc = try await db.collection("users").document(uid).getDocument()
            if let data = doc.data(),
               let email = data["email"] as? String,
               let displayName = data["displayName"] as? String {
                self.user = AppUser(id: uid, email: email, displayName: displayName)
            }
        } catch {
            print("Error loading user: \(error.localizedDescription)")
        }
    }
}
