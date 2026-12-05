import UIKit
import UniformTypeIdentifiers

/// Abre o seletor de arquivos do iOS direto pelo UIKit, sem depender dos
/// modificadores de apresentação do SwiftUI. Com `asCopy: true` o sistema entrega
/// uma cópia do arquivo dentro do app (inclusive os que estão no iCloud Drive).
final class AudioImporter: NSObject, UIDocumentPickerDelegate {
    static let shared = AudioImporter()

    private var completion: (([URL]) -> Void)?

    @MainActor
    func present(completion: @escaping ([URL]) -> Void) {
        self.completion = completion

        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.audio], asCopy: true)
        picker.allowsMultipleSelection = true
        picker.delegate = self

        // Pequena espera para o menu terminar de fechar antes de abrir o seletor.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            Self.topViewController()?.present(picker, animated: true)
        }
    }

    @MainActor
    private static func topViewController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let scene = scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first
        var top = scene?.windows.first(where: { $0.isKeyWindow })?.rootViewController
        while let presented = top?.presentedViewController {
            top = presented
        }
        return top
    }

    // MARK: - UIDocumentPickerDelegate

    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        let done = completion
        completion = nil
        done?(urls)
    }

    func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
        completion = nil
    }
}
