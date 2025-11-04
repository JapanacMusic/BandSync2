import SwiftUI

struct ContentView: View {
    @StateObject private var authVM = AuthViewModel()
    @State private var email = ""
    @State private var password = ""
    @State private var displayName = ""
    @State private var isRegistering = false

    var body: some View {
        ZStack {
            // 🎨 BandSync pozadina (uvek aktivna)
            LinearGradient(
                gradient: Gradient(colors: [
                    Color(red: 8/255, green: 29/255, blue: 21/255),   // tamno-zelena (gore)
                    Color(red: 39/255, green: 71/255, blue: 53/255)   // selenit-zelena (dole)
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            // 🔐 Auth switching
            Group {
                if authVM.user != nil {
                    // ✅ Posle logina otvara se HomeView (kalendar)
                    ZStack {
                        // 💚 Pozadina i ovde, da bude iznad NavigationView-a
                        LinearGradient(
                            gradient: Gradient(colors: [
                                Color(red: 8/255, green: 29/255, blue: 21/255),
                                Color(red: 39/255, green: 71/255, blue: 53/255)
                            ]),
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                        .ignoresSafeArea()

                        HomeView()
                            .environmentObject(authVM)
                            .background(Color.clear)
                            .transition(.opacity.combined(with: .scale))
                    }
                } else {
                    // 🧩 Login / Registracija
                    VStack(spacing: 25) {
                        // 🖼️ LOGO / Ikonica
                        Image("Icon")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 150, height: 150)
                            .cornerRadius(25)
                            .shadow(color: .black.opacity(0.35), radius: 8, x: 0, y: 4)
                            .padding(.bottom, 10)
                        
                        // 🔠 Naslov
                        Text(isRegistering ? "Registracija" : "Prijava")
                            .font(.largeTitle.bold())
                            .foregroundColor(.white)
                            .padding(.bottom, 10)
                        
                        // 🧾 Polja
                        VStack(spacing: 16) {
                            if isRegistering {
                                TextField("Ime", text: $displayName)
                                    .textFieldStyle(.roundedBorder)
                                    .disableAutocorrection(true)
                            }
                            
                            TextField("Email", text: $email)
                                .textFieldStyle(.roundedBorder)
                                .keyboardType(.emailAddress)
                                .textInputAutocapitalization(.never)
                            
                            SecureField("Lozinka", text: $password)
                                .textFieldStyle(.roundedBorder)
                        }
                        .padding(.horizontal, 40)
                        
                        // 🔘 Dugme
                        Button {
                            Task {
                                do {
                                    if isRegistering {
                                        try await authVM.register(
                                            email: email,
                                            password: password,
                                            displayName: displayName
                                        )
                                    } else {
                                        try await authVM.login(
                                            email: email,
                                            password: password
                                        )
                                    }
                                } catch {
                                    print("Greška: \(error.localizedDescription)")
                                }
                            }
                        } label: {
                            Text(isRegistering ? "Registruj se" : "Prijavi se")
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.white)
                                .foregroundColor(Color(red: 8/255, green: 29/255, blue: 21/255))
                                .cornerRadius(12)
                                .shadow(color: .black.opacity(0.25), radius: 5, x: 0, y: 3)
                                .padding(.horizontal, 40)
                        }
                        
                        // 🔄 Prelazak login/register
                        Button {
                            withAnimation(.easeInOut) {
                                isRegistering.toggle()
                            }
                        } label: {
                            Text(isRegistering ? "Već imaš nalog? Prijavi se" : "Nemaš nalog? Registruj se")
                                .foregroundColor(.white)
                                .font(.footnote)
                        }
                    }
                    .padding(.vertical, 60)
                    .transition(.opacity)
                }
            }
        }
        .animation(.easeInOut, value: authVM.user)
    }
}
