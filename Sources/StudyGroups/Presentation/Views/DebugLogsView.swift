import SwiftUI
import iCloudIntegration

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
            .sheet(isPresented: $showShareSheet) {
                if let url = logFileURL {
                    ShareSheet(urls: [url])
                }
            }
        }
    }
    
    private func refreshLogs() {
        Task {
            logContents = await LogManager.shared.getLogContents() ?? "No logs available"
            logFileURL = await LogManager.shared.getLogFileURL()
        }
    }
    
    private func exportLogs() {
        Task {
            logFileURL = await LogManager.shared.exportLogs()
            if logFileURL != nil {
                showShareSheet = true
            }
        }
    }
    
    private func copyToClipboard() {
        Task {
            if let contents = await LogManager.shared.getLogContents() {
                UIPasteboard.general.string = contents
            }
        }
    }
}

/// Share sheet for exporting logs
struct ShareSheet: UIViewControllerRepresentable {
    let urls: [URL]
    
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: urls, applicationActivities: nil)
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

#Preview {
    DebugLogsView()
}
