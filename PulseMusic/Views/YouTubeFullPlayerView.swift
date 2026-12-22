import SwiftUI
import WebKit

struct YouTubeFullPlayerSheet: View {
    let track: Track
    @Environment(\.dismiss) var dismiss
    @Environment(\.openURL) var openURL

    private var searchURL: URL {
        let query = "\(track.artist) \(track.title) official audio"
            .addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        return URL(string: "https://m.youtube.com/results?search_query=\(query)")!
    }

    var body: some View {
        NavigationStack {
            YouTubeWebView(url: searchURL)
                .ignoresSafeArea(edges: .bottom)
                .navigationTitle(track.title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cerrar") { dismiss() }
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            openURL(searchURL)
                        } label: {
                            Label("App YouTube", systemImage: "arrow.up.right.square")
                        }
                    }
                }
        }
    }
}

struct YouTubeWebView: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.backgroundColor = .black
        webView.isOpaque = false
        webView.load(URLRequest(url: url))
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
