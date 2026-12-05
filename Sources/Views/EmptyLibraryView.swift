import SwiftUI
import MediaPlayer

struct EmptyLibraryView: View {
    @EnvironmentObject private var library: LibraryStore
    @Binding var showImporter: Bool

    var body: some View {
        VStack(spacing: 14) {
            Spacer()

            Image(systemName: "music.note.list")
                .font(.system(size: 54, weight: .light))
                .foregroundStyle(.secondary)

            Text("Nenhuma faixa ainda")
                .font(.system(size: 20, weight: .semibold))

            Text("Permita o acesso à biblioteca de Música ou importe arquivos de áudio do app Arquivos.")
                .font(.system(size: 15))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            VStack(spacing: 10) {
                switch library.mediaStatus {
                case .notDetermined:
                    Button("Permitir acesso à biblioteca") {
                        Task { await library.requestMediaAccess() }
                    }
                    .buttonStyle(.borderedProminent)
                case .denied, .restricted:
                    Button("Abrir Ajustes do iPhone") {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }
                    .buttonStyle(.borderedProminent)
                default:
                    EmptyView()
                }

                Button("Importar arquivos de áudio") {
                    showImporter = true
                }
                .buttonStyle(.bordered)
            }
            .padding(.top, 8)

            Spacer()
        }
        .padding(32)
        .frame(maxWidth: .infinity)
    }
}
