import SwiftUI
import WebKit

struct VenomRootView: View {
    @State private var isLoading = true
    @State private var failed = false
    @State private var reloadTick = 0

    var body: some View {
        ZStack {
            Color(red: 9 / 255, green: 9 / 255, blue: 11 / 255).ignoresSafeArea()
            VenomWebView(
                url: URL(string: "https://venom.mom/discover.html")!,
                isLoading: $isLoading,
                failed: $failed,
                reloadTick: reloadTick
            )
            .ignoresSafeArea(edges: .bottom)

            if failed {
                VStack(spacing: 14) {
                    Text("Connection unavailable")
                        .font(.headline)
                        .foregroundColor(.white)
                    Button("Retry") {
                        failed = false
                        isLoading = true
                        reloadTick += 1
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(Color(red: 1.0, green: 85 / 255, blue: 0.0))
                    .foregroundColor(.white)
                    .cornerRadius(10)
                }
            } else if isLoading {
                ProgressView()
                    .tint(Color(red: 1.0, green: 85 / 255, blue: 0.0))
                    .scaleEffect(1.2)
            }
        }
    }
}

struct VenomWebView: UIViewRepresentable {
    let url: URL
    @Binding var isLoading: Bool
    @Binding var failed: Bool
    let reloadTick: Int

    func makeCoordinator() -> Coordinator {
        Coordinator(isLoading: $isLoading, failed: $failed)
    }

    func makeUIView(context: Context) -> WKWebView {
        let cfg = WKWebViewConfiguration()
        cfg.allowsInlineMediaPlayback = true
        cfg.allowsPictureInPictureMediaPlayback = true
        cfg.mediaTypesRequiringUserActionForPlayback = []
        let view = WKWebView(frame: .zero, configuration: cfg)
        view.navigationDelegate = context.coordinator
        view.allowsBackForwardNavigationGestures = true
        view.isOpaque = false
        let bg = UIColor(red: 9 / 255, green: 9 / 255, blue: 11 / 255, alpha: 1)
        view.backgroundColor = bg
        view.scrollView.backgroundColor = bg
        view.scrollView.bounces = true
        view.load(URLRequest(url: url))
        return view
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        if context.coordinator.lastReload != reloadTick {
            context.coordinator.lastReload = reloadTick
            uiView.load(URLRequest(url: url))
        }
    }

    final class Coordinator: NSObject, WKNavigationDelegate {
        @Binding var isLoading: Bool
        @Binding var failed: Bool
        var lastReload = 0

        init(isLoading: Binding<Bool>, failed: Binding<Bool>) {
            _isLoading = isLoading
            _failed = failed
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            isLoading = false
            failed = false
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            isLoading = false
            failed = true
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            isLoading = false
            failed = true
        }
    }
}
