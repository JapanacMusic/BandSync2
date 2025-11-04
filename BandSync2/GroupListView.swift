import SwiftUI

struct GroupListView: View {
    var body: some View {
        VStack(spacing: 12) {
            Text("📋 Moje grupe")
                .font(.title2.bold())
            Text("Ovde će se prikazati sve grupe korisnika.")
                .foregroundColor(.gray)
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
        .padding()
        .navigationTitle("Moje grupe")
    }
}
