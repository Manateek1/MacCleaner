import SwiftUI

struct HomeView: View {
    @ObservedObject var model: ScanViewModel
    let onNavigate: (AppSection) -> Void

    @AppStorage("MacCleaner.favoriteToolSections")
    private var storedFavorites = "smartScan,largeFiles,similarPhotos"

    private var favorites: [AppSection] {
        let pinned = MyToolsFavorites.parse(storedFavorites)
        return AppSection.allCases.filter { $0 != .overview && pinned.contains($0) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text("Home")
                    .font(.system(size: 34, weight: .semibold))
                    .accessibilityAddTraits(.isHeader)

                HStack(spacing: 16) {
                    scanCard
                    storageCard
                        .frame(width: 280)
                }

                if model.isRestoringReview {
                    ProgressView("Opening saved review…")
                        .controlSize(.small)
                        .padding(.horizontal, 4)
                } else if let result = model.currentResult, !model.isScanning {
                    latestReview(result)
                }

                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("What do you want to do?")
                            .font(.title2.weight(.semibold))
                            .accessibilityAddTraits(.isHeader)
                        Spacer()
                        Button("Browse All Tools", systemImage: "square.grid.2x2") {
                            onNavigate(.tools)
                        }
                        .buttonStyle(.bordered)
                    }
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 208), spacing: 12)], spacing: 12) {
                        destination(.largeFiles, title: "Find large files", summary: "Sort files by size or age.", color: .blue)
                        destination(.duplicates, title: "Find exact copies", summary: "Review matches and pick a copy to keep.", color: .indigo)
                        destination(.junk, title: "Review temporary files", summary: "Find recognized caches and logs.", color: .teal)
                        destination(.similarPhotos, title: "Compare photos", summary: "Find exact and similar images.", color: .purple)
                        destination(.applications, title: "Manage installed apps", summary: "See app sizes and review removals.", color: .orange)
                        destination(.maintenance, title: "Check Mac health", summary: "See memory pressure, battery and disk status.", color: .pink)
                    }
                }

                if !favorites.isEmpty {
                    VStack(alignment: .leading, spacing: 9) {
                        Text("Favorites")
                            .font(.headline)
                            .accessibilityAddTraits(.isHeader)
                        ScrollView(.horizontal) {
                            HStack(spacing: 8) {
                                ForEach(favorites) { section in
                                    Button(section.title, systemImage: section.symbol) {
                                        onNavigate(section)
                                    }
                                    .buttonStyle(.bordered)
                                }
                            }
                            .padding(.vertical, 3)
                        }
                    }
                }

                HomeActivityView(activity: model.activity, onOpen: { onNavigate(.activity) })
            }
            .padding(26)
            .frame(maxWidth: 1060)
            .frame(maxWidth: .infinity, alignment: .center)
        }
        .accessibilityIdentifier("home-scroll")
        .task { model.refreshStorage() }
    }

    private var scanCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(model.activeScanSection?.title ?? "Smart Scan", systemImage: "sparkle.magnifyingglass")
                .font(.title.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            Text(model.isScanning ? model.progress.stage : "Find large files, exact copies, and common caches in one read-only scan.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            if model.isScanning {
                ProgressView()
                    .controlSize(.small)
                    .accessibilityLabel("Scan in progress")
            }
            Button(model.isScanning ? "View Scan Progress" : "Open Smart Scan",
                   systemImage: model.isScanning ? "arrow.right" : "magnifyingglass") {
                onNavigate(model.activeScanSection ?? .smartScan)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .accessibilityIdentifier("home-open-scan")
        }
        .padding(20)
        .frame(maxWidth: .infinity, minHeight: 158, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 17)
                .fill(
                    LinearGradient(colors: [MacCleanerTheme.accent.opacity(0.16), Color.teal.opacity(0.065)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                )
        }
        .overlay {
            RoundedRectangle(cornerRadius: 17)
                .strokeBorder(MacCleanerTheme.accent.opacity(0.18))
        }
    }

    private var storageCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Startup Disk", systemImage: "internaldrive")
                    .font(.headline)
                Spacer()
                Button {
                    model.refreshStorage()
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Refresh storage")
                .help("Refresh storage")
            }
            if model.storage.totalBytes > 0 {
                Text("\(model.storage.availableBytes.formattedByteCount) available")
                    .font(.title2.weight(.semibold).monospacedDigit())
                ProgressView(value: model.storage.usedFraction)
                    .tint(model.storage.usedFraction >= 0.9 ? .orange : MacCleanerTheme.accent)
                    .accessibilityLabel("Startup disk used")
                    .accessibilityValue(model.storage.usedFraction.formatted(.percent.precision(.fractionLength(0))))
                Text("\(model.storage.usedBytes.formattedByteCount) used of \(model.storage.totalBytes.formattedByteCount)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            } else {
                Text("Storage information is unavailable.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            Button("Explore Storage", systemImage: "arrow.right") { onNavigate(.spaceLens) }
                .buttonStyle(.link)
                .accessibilityIdentifier("home-tool-spaceLens")
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 158, alignment: .leading)
        .cleanerCard(cornerRadius: 17)
    }

    private func latestReview(_ result: ScanResult) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.title3)
                .foregroundStyle(MacCleanerTheme.accent)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 5) {
                Text("Latest file review")
                    .font(.headline)
                Text("\(result.kind.title) · \(result.scopeName) · \(result.items.count.formatted()) findings")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                Text(result.finishedAt.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 4)
            Button("Open Review") { onNavigate(AppSection(scanKind: result.kind)) }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("home-open-latest-review")
        }
        .padding(14)
        .cleanerCard()
    }

    private func destination(_ section: AppSection, title: String, summary: String, color: Color) -> some View {
        Button {
            onNavigate(section)
        } label: {
            HStack(alignment: .top, spacing: 9) {
                Image(systemName: section.symbol)
                    .font(.system(size: 14, weight: .semibold))
                    .frame(width: 30, height: 30)
                    .foregroundStyle(color)
                    .background(color.opacity(0.11), in: RoundedRectangle(cornerRadius: 8))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                    Text(summary)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .padding(.top, 4)
                    .accessibilityHidden(true)
            }
            .padding(11)
            .frame(maxWidth: .infinity, minHeight: 66, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(HomeToolButtonStyle())
        .accessibilityIdentifier("home-tool-\(section.rawValue)")
    }
}

private struct HomeToolButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .cleanerCard(cornerRadius: 12)
            .overlay {
                if configuration.isPressed {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(MacCleanerTheme.accentSoft)
                        .allowsHitTesting(false)
                }
            }
    }
}

private struct HomeActivityView: View {
    @ObservedObject var activity: ActivityStore
    let onOpen: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "clock")
                .foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 4) {
                Text("Recent activity").font(.headline)
                if let latest = activity.entries.first {
                    Text("\(latest.title) · \(latest.date.formatted(date: .abbreviated, time: .omitted))")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                } else {
                    Text("No recorded activity.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            Button("View Activity", action: onOpen)
                .buttonStyle(.link)
        }
        .padding(.vertical, 4)
    }
}
