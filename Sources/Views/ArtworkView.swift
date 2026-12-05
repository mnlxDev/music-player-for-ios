import SwiftUI

/// Capa quadrada da faixa, com um fundo de cor quando a faixa não tem imagem.
struct ArtworkView: View {
    let track: Track?
    var cornerRadius: CGFloat = 10

    @State private var image: UIImage?

    var body: some View {
        Color.clear
            .overlay {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else {
                    placeholder
                }
            }
            .aspectRatio(1, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .task(id: track?.id) {
                image = nil
                guard let track else { return }
                image = await ArtworkLoader.shared.image(for: track)
            }
    }

    private var placeholder: some View {
        GeometryReader { geo in
            ZStack {
                LinearGradient(
                    colors: [Color.accentColor.opacity(0.55), Color.accentColor.opacity(0.2)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                Image(systemName: "music.note")
                    .font(.system(size: geo.size.width * 0.4, weight: .light))
                    .foregroundStyle(.white.opacity(0.85))
            }
        }
    }
}
