// SPDX-License-Identifier: AGPL-3.0-only
import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

/// The ways to bring in a paper: the camera, photos or a file. What comes out is a PDF, or nil when it could not be read.
struct AddPDFMenu: View {
    static let problem = "That could not be read as a PDF or a picture."

    let title: String
    let receive: (_ pdf: Data?, _ name: String) -> Void
    @State private var scanning = false
    @State private var scanned: [UIImage]?
    @State private var importing = false
    @State private var picking = false
    @State private var picked: [PhotosPickerItem] = []

    var body: some View {
        Menu(title, systemImage: "plus") {
            if DocumentScanner.isAvailable {
                Button("Scan", systemImage: "doc.viewfinder") { scanning = true }
            }
            Button("Photos", systemImage: "photo") { picking = true }
            Button("Files", systemImage: "folder") { importing = true }
        }
        // On the menu, not a section: a section hands its modifiers to every row in it.
        .fullScreenCover(isPresented: $scanning) {
            // Two sheets cannot change places at once, so the next one waits for the camera to go.
            if let images = scanned { receive(PDFMaker.pdf(from: images), "") }
            scanned = nil
        } content: {
            DocumentScanner { images in
                scanned = images
                scanning = false
            }
            .ignoresSafeArea()
        }
        .photosPicker(isPresented: $picking, selection: $picked, matching: .images)
        .onChange(of: picked) { _, items in
            guard !items.isEmpty else { return }
            picked = []
            Task {
                var images: [UIImage] = []
                for item in items {
                    if let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) {
                        images.append(image)
                    }
                }
                receive(images.count == items.count ? PDFMaker.pdf(from: images) : nil, "")
            }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.pdf, .image]) { result in
            guard case let .success(url) = result else { return }
            let mayRead = url.startAccessingSecurityScopedResource()
            defer { if mayRead { url.stopAccessingSecurityScopedResource() } }
            receive(
                (try? Data(contentsOf: url)).flatMap { PDFMaker.pdf(from: $0) },
                url.deletingPathExtension().lastPathComponent)
        }
    }
}
