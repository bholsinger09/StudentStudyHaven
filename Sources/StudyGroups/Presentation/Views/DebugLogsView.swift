import SwiftUI
import iCloudIntegration

#if os(iOS)
/// Debug screen to view and export logs
public struct DebugLogsView: View {
    @State private var logContents: String = "Loading logs..."
    @State private var showShareSheet = false
    @State private var logFileURL: URL?
    
    public init() {}
    
    public var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                // Logs display
                ScrollView {
                    Text(logContents)
                        .font(.system(.caption2, design: .monospaced))
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .background(Color.black)
                .foregroundColor(.green)
                .cornerRadius(8)
                
                // Action buttons
                HStack(spacing: 12) {
                    Button(action: refreshLogs) {
                        Label("Refresh", systemImage: "arrow.clockwise")
                    }
                    .buttonStyle(.bordered)
                    
                    Button(action: exportLogs) {
                        Label("Export", systemImage: "square.and.arrow.up")
                    }
                    .buttonStyle(.bordered)
                    .disabled(logFileURL == nil)
                    
                    Button(action: copyToClipboard) {
                        Label("Copy", systemImage: "doc.on.doc")
                    }
                    .buttonStyle(.bordered)
                }
                .padding()
            }
            .navigationTitle("Debug Logs")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                refreshLogs()
            }
            #if os(iOS)
            .sheet(isPresented: $showShareSheet) {
                if let url = logFileURL {
                    ShareSheet(urls: [url])
                }
            }
            #endif
        }
    }
    
    private func refreshLogs() {
        Task {
            logContents = LogManager.shared.getLogContents() ?? "No logs available"
            logFileURL = LogManager.shared.getLogFileURL()
        }
    }
    
    private func exportLogs() {
        Task {
            logFileURL = LogManager.shared.exportLogs()
            if logFileURL != nil {
                showShareSheet = true
            }
        }
    }
    
    private func copyToClipboard() {
        Task {
            if let contents = LogManager.shared.getLogContents() {
                UIPasteboard.general.string = contents
            }
        }
    }
}

/// Share sheet for exporting logs
#if os(iOS)
struct ShareSheet: UIViewControllerRepresentable {
    let urls: [URL]
    
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: urls, applicationActivities: nil)
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
#endif

#Preview {
    DebugLogsView()
}
#endif
