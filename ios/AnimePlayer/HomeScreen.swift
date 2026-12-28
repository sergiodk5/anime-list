import SwiftUI
import UniformTypeIdentifiers

struct HomeScreen: View {
    @State private var store: TrackingStore
    @State private var browser: BrowserModel
    @State private var selectedList = TrackedList.watching
    @State private var showsBrowser = false
    @State private var picksFile = false
    @State private var importMessage: String?

    init(store: TrackingStore = TrackingStore()) {
        _store = State(initialValue: store)
        _browser = State(initialValue: BrowserModel(store: store))
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if let problem = browser.setupProblem { ProblemBanner(text: problem) }
                listPicker
                animeList
            }
            .navigationTitle("My Anime")
            .toolbar { toolbar }
        }
        .tint(.purple)
        .preferredColorScheme(.dark)
        .fullScreenCover(isPresented: $showsBrowser) { PlayerScreen(browser: browser) }
        .fileImporter(isPresented: $picksFile, allowedContentTypes: [.json], onCompletion: importLists)
        .alert("Import", isPresented: showsImportMessage, presenting: importMessage) { _ in
            Button("OK") {}
        } message: { Text($0) }
    }

    private var listPicker: some View {
        Picker("List", selection: $selectedList) {
            ForEach(TrackedList.allCases) { list in
                Text("\(list.rawValue) \(store.anime(in: list).count)").tag(list)
            }
        }
        .pickerStyle(.segmented)
        .padding()
    }

    private var animeList: some View {
        let anime = store.anime(in: selectedList)
        return List(anime) { item in
            AnimeRow(anime: item) { open(item.pageURL) }
        }
        .listStyle(.plain)
        .overlay {
            if anime.isEmpty { emptyState }
        }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("Nothing here yet", systemImage: "tv")
        } description: {
            Text("Import the file you exported from the Chrome extension, or browse anichi and add some.")
        } actions: {
            Button("Import lists") { picksFile = true }.buttonStyle(.borderedProminent)
            Button("Browse anichi", action: browse)
        }
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button("Import lists", systemImage: "square.and.arrow.down") { picksFile = true }
        }
        ToolbarItem(placement: .topBarTrailing) {
            Button("Browse anichi", systemImage: "safari", action: browse)
        }
    }

    private var showsImportMessage: Binding<Bool> {
        Binding { importMessage != nil } set: { if !$0 { importMessage = nil } }
    }

    private func open(_ url: URL) {
        showsBrowser = true
        Task { await browser.open(url) }
    }

    private func browse() {
        if browser.hasPage { showsBrowser = true } else { open(BrowserModel.home) }
    }

    private func importLists(_ selection: Result<URL, Error>) {
        do {
            let url = try selection.get()
            let isScoped = url.startAccessingSecurityScopedResource()
            defer { if isScoped { url.stopAccessingSecurityScopedResource() } }
            try store.importBackup(Data(contentsOf: url))
            if browser.hasPage { browser.reload() }
            let counts = TrackedList.allCases.map { "\(store.anime(in: $0).count) \($0.rawValue.lowercased())" }
            importMessage = "Your lists now have \(counts.formatted())."
        } catch {
            importMessage = error.localizedDescription
        }
    }
}

private struct AnimeRow: View {
    let anime: TrackedAnime
    let open: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            poster
            VStack(alignment: .leading, spacing: 4) {
                Text(anime.title).font(.headline).lineLimit(2)
                if let progress = anime.progressText {
                    Text(progress).font(.subheadline).foregroundStyle(.secondary)
                }
                if let next = anime.nextEpisode {
                    airingText(next).font(.caption).foregroundStyle(.purple)
                }
            }
            Spacer(minLength: 0)
            Button(anime.currentEpisode == nil ? "Open" : "Continue", action: open)
                .buttonStyle(.borderedProminent)
                .accessibilityLabel(anime.currentEpisode == nil ? "Open \(anime.title)" : "Continue \(anime.title)")
        }
        .padding(.vertical, 4)
    }

    private var poster: some View {
        AsyncImage(url: anime.posterURL) { image in
            image.resizable().scaledToFill()
        } placeholder: {
            ZStack {
                Color.purple.opacity(0.3)
                Text(anime.title.prefix(1)).font(.title2.bold())
            }
        }
        .frame(width: 56, height: 80)
        .clipShape(.rect(cornerRadius: 8))
        .accessibilityHidden(true)
    }

    private func airingText(_ next: TrackedAnime.NextEpisode) -> Text {
        next.airsAt > .now
            ? Text("Ep \(String(next.number)) airs \(next.airsAt, format: .relative(presentation: .named))")
            : Text("Ep \(String(next.number)) is out")
    }
}
