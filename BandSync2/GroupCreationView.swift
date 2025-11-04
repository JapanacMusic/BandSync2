import SwiftUI

struct GroupCreationView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var authVM: AuthViewModel   // ✅ Dodato
    
    
    @State private var groupName = ""
    @State private var description = ""
    // 🔹 Boja grupe (korisnik bira)
    @State private var groupColor: Color = .green

    @State private var isSaving = false
    @State private var currentMonthOffset = 0
    @State private var selectedDate = Date()
    
    private let days = ["Pon","Uto","Sre","Čet","Pet","Sub","Ned"]
    private var calendar = Calendar(identifier: .gregorian)
    
    private var displayMonth: Date {
        calendar.date(byAdding: .month, value: currentMonthOffset, to: Date()) ?? Date()
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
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
                        Text("Nova grupa")
                            .font(.title2.bold())
                            .foregroundColor(.white)
                            .padding(.top, 10)
                        
                        HStack {
                            Text("Naziv:")
                                .foregroundColor(.white.opacity(0.8))
                                .frame(width: 70, alignment: .leading)
                            
                            ZStack(alignment: .leading) {
                                if groupName.isEmpty {
                                    Text("Unesi naziv grupe")
                                        .foregroundColor(.white.opacity(0.4))
                                }
                                
                                TextField("", text: $groupName)
                                    .foregroundColor(.white)
                                    .padding(8)
                                    .background(Color.white.opacity(0.12))
                                    .cornerRadius(8)
                            }
                        }
                        .padding(.horizontal, 20)
                        
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Opis")
                                .foregroundColor(.white.opacity(0.7))
                                .font(.caption)
                            
                            ZStack(alignment: .topLeading) {
                                if description.isEmpty {
                                    Text("Unesi opis grupe...")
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
                        // ✅ Izbor boje grupe
                        ColorPicker("Boja grupe", selection: $groupColor)
                            .padding(.horizontal, 20)
                            .padding(.top, 6)

                        
                        Button {
                            saveGroup() // ✅ sada radi pravo čuvanje
                        } label: {
                            HStack {
                                Image(systemName: "checkmark.circle.fill")
                                Text("Sačuvaj grupu")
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
                
                if isSaving {
                    loadingOverlay
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Zatvori") { dismiss() }
                        .foregroundColor(.white)
                }
            }
        }
    }
    
    // ✅ Pravi upis grupe u Firestore
    private func saveGroup() {
        guard let userId = authVM.user?.id else {
            print("❌ Nema userId iz AuthViewModel")
            return
        }
        guard !groupName.isEmpty else { return }
        
        isSaving = true
        
        let uiColor = UIColor(groupColor)
        let hex = uiColor.toHex() ?? "#006633" // fallback ako ne uspe konverzija

        let newGroup = GroupModel(
            name: groupName,
            description: description,
            members: [userId],
            colorHex: hex // ✅ čuvamo boju
        )

        
        Task {
            do {
                try await GroupService().createGroup(newGroup)
                
                DispatchQueue.main.async {
                    NotificationCenter.default.post(name: .refreshGroups, object: nil)
                    isSaving = false
                    dismiss()
                }

            } catch {
                print("❌ Greška pri upisu grupe: \(error.localizedDescription)")
                
                DispatchQueue.main.async {
                    isSaving = false
                }
            }
        }
    }
    
    private var loadingOverlay: some View {
        ZStack {
            Color.black.opacity(0.4).ignoresSafeArea()
            VStack(spacing: 10) {
                ProgressView().tint(.white)
                Text("Čuvanje...")
                    .foregroundColor(.white)
                    .font(.headline)
            }
            .padding(20)
            .background(Color.black.opacity(0.6))
            .cornerRadius(16)
        }
    }
} // ← OVO zatvara GroupCreationView ✅

// ✅ OVO SADA DODAJ
import UIKit

extension UIColor {
    func toHex() -> String? {
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0

        guard getRed(&r, green: &g, blue: &b, alpha: &a) else { return nil }

        return String(format: "#%02X%02X%02X",
                      Int(r * 255),
                      Int(g * 255),
                      Int(b * 255))
    }
}

// ✅ KRAJ FAJLA

