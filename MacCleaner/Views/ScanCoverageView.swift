import SwiftUI

struct ScanCoverageView: View {
    let result: ScanResult
    @ObservedObject var model: ScanViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Label(result.scopeName, systemImage: result.isWholeMac ? "desktopcomputer" : "folder")
                    .lineLimit(1)
                    .help(result.rootPath)
                Text("·")
                Text("\(result.filesVisited.formatted()) files checked")
                    .monospacedDigit()
                Text("·")
                Text(result.finishedAt.formatted(date: .abbreviated, time: .shortened))
                Spacer()
                if result.skippedItems > 0 {
                    Label("\(result.skippedItems.formatted()) skipped", systemImage: "folder.badge.questionmark")
                }
                if result.wasTruncated {
                    Label("Partial scan", systemImage: "exclamationmark.triangle")
                        .foregroundStyle(.orange)
                }
            }
            .font(.callout)
            .foregroundStyle(.secondary)

            DisclosureGroup("Coverage and access") {
                ViewThatFits(in: .vertical) {
                    details
                    ScrollView { details }
                        .frame(height: 126)
                }
                .frame(maxHeight: 164, alignment: .topLeading)
                .padding(.top, 8)
            }
            .font(.callout)
        }
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Scanned \(result.entriesVisited.formatted()) files and folders. \(result.skippedItems.formatted()) locations were skipped or unavailable. \(result.excludedLocations.count.formatted()) folder exclusions applied.")
            if result.wasTruncated {
                Text("Reached the \(result.entryLimit.formatted())-item limit. Some files and folders are outside this review.")
                    .foregroundStyle(.orange)
            }
            if result.isWholeMac {
                Text("Whole-Mac scans include accessible local files and connected local drives. macOS protections, network drives, and excluded folders limit coverage. App data and files in other accounts can appear as view-only.")
                if let message = model.scanResultPersistenceMessage {
                    Text(message).foregroundStyle(.orange)
                } else if model.hasSavedFullDiskReview {
                    Text("This review is saved on this Mac. You can clear it in Settings.")
                }
            }
            if let count = result.cloudFilesLocallyAvailable {
                Text("\(count.formatted()) local iCloud Desktop files were checked as view-only.")
            }
            if let count = result.cloudFilesNotLocallyAvailable, count > 0 {
                Text("\(count.formatted()) cloud-only items were skipped without downloading.")
            }
            if result.cloudDesktopAccessUnavailable == true {
                Button("Allow iCloud Desktop Access") { model.requestICloudDesktopAccess() }
                    .buttonStyle(.link)
                    .disabled(model.isScanning || model.isCleaning)
            }
            if result.skippedItems > 0 {
                Text("Skipped or unavailable locations").fontWeight(.medium)
                ForEach(Array(result.displayedSkippedLocations.enumerated()), id: \.offset) { _, path in
                    Text(path).font(.caption.monospaced()).textSelection(.enabled)
                }
                if result.omittedSkippedLocationCount > 0 {
                    Text("\(result.omittedSkippedLocationCount.formatted()) more locations were skipped or unavailable.")
                }
            }
            if !result.excludedLocations.isEmpty {
                Text("Excluded in Settings").fontWeight(.medium)
                ForEach(Array(result.excludedLocations.prefix(5)), id: \.self) { path in
                    Text(path).font(.caption.monospaced()).textSelection(.enabled)
                }
                if result.excludedLocations.count > 5 {
                    Text("Open Settings to see every excluded folder.")
                }
            }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
    }
}
