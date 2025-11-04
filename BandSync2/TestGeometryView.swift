import SwiftUI

struct TestGeometryView: View {
    var body: some View {
        GeometryReader { geo in
            ZStack {
                // 🔹 BACKGROUND GRADIENT (ako slika ima drugačiji odnos)
                LinearGradient(
                    gradient: Gradient(colors: [
                        Color(red: 8/255, green: 29/255, blue: 21/255),
                        Color(red: 39/255, green: 71/255, blue: 53/255)
                    ]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                // 🔹 Tvoja slika
                Image("imageBackground")
                    .resizable()
                    .aspectRatio(contentMode: .fit) // čuva proporcije
                    .frame(width: geo.size.width, height: geo.size.height)
                    .position(x: geo.size.width / 2, y: geo.size.height / 2)
                    .ignoresSafeArea()
            }
        }
    }
}

#Preview {
    TestGeometryView()
}
