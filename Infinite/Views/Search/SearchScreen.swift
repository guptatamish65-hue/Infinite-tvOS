import SwiftUI

// ─────────────────────────────────────────────────────────────────────────────
//  Search: language in, kinds out.
//
//  You can type a sentence. Your proxy reads it and returns the same intent
//  struct the chips below show, so you can correct the machine instead of
//  re-typing. Results are always separated into Movies / Series / People, and
//  every single one of them is a way in.
// ─────────────────────────────────────────────────────────────────────────────

struct SearchScreen: View {
    @State private var response: SearchResponse?
    @State private var intentOverride: SearchIntent?
    @State private var filter: SearchEntity? = nil
    @EnvironmentObject private var router: Router
    /// focus + a deterministic default so the keyboard is up the moment the
    /// screen opens, instead of the user hunting for the field with the remote
    @FocusState private var searchFocused: Bool
    @Namespace private var searchScope
    @EnvironmentObject private var settings: SettingsStore

    private let suggestions = [
        "something like Severance but warmer",
        "slow sci-fi under 100 minutes",
        "films with Tomás Rehn",
        "directed by Ana Ferreira",
    ]

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 26) {
                header

                if let intent = response?.intent, !intent.isEmpty {
                    intentChips(intent)
                }

                filterRow

                if let response {
                    if response.hits.isEmpty {
                        emptyState
                    } else {
                        sections(response.hits)
                    }
                }
            }
            .padding(.top, 130)
            .padding(.bottom, 120)
        }
        .task {
            await run()
            // the keyboard comes up on arrival — that is what a search screen is for
            try? await Task.sleep(nanoseconds: 450_000_000)
            searchFocused = true
        }
    }

    // ── header ───────────────────────────────────────────────────────────────
    private var header: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 12) {
                InfiniteMark(treatment: .loop).frame(width: 44, height: 22)
                Text("SEARCH · \(APIClient.shared.usingDemo ? "DEMO LIBRARY" : "YOUR SERVER")")
                    .font(.system(size: 12, weight: .heavy)).tracking(2.6)
                    .foregroundStyle(.white.opacity(0.4))
            }

            HStack(spacing: 18) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.5))

                TextField("Ask for anything", text: queryBinding)
                    .font(.system(size: 34, weight: .medium))
                    .textFieldStyle(.plain)
                    .focused($searchFocused)
                    .prefersDefaultFocus(true, in: searchScope)
                    .onSubmit {
                        searchFocused = false
                        Task { await run() }
                    }

                Button { Task { await run() } } label: {
                    HStack(spacing: 10) {
                        InfiniteMark(treatment: .aperture).frame(width: 30, height: 15)
                        Text("AI").font(.system(size: 14, weight: .heavy)).tracking(1.4)
                        if let ms = response?.tookMilliseconds {
                            Text("\(ms) ms").font(.system(size: 13, weight: .medium))
                                .foregroundStyle(.white.opacity(0.5))
                        }
                    }
                    .padding(.horizontal, 18).padding(.vertical, 10)
                    .background(Capsule().fill(Brand.loopFrom.opacity(0.22)))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 26)
            .padding(.vertical, 18)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Theme.current.panelMaterial)
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(searchFocused ? Color.white.opacity(0.55)
                                                    : Color.white.opacity(0.12),
                                      lineWidth: searchFocused ? 2.5 : 1))
            )
            .animation(.easeOut(duration: 0.15), value: searchFocused)

            HStack(spacing: 8) {
                Image(systemName: "keyboard")
                    .font(.system(size: 13, weight: .semibold))
                Text(searchFocused
                     ? "Type with the remote, then press Menu to close the keyboard"
                     : "Select the field to type · or pick a suggestion below")
                    .font(.system(size: 14, weight: .medium))
                Spacer()
            }
            .foregroundStyle(.white.opacity(0.34))
            .padding(.horizontal, 4)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(suggestions, id: \.self) { suggestion in
                        Button {
                            router.searchQuery = suggestion
                            intentOverride = nil
                            Task { await run() }
                            router.say("Searching: \(suggestion)")
                        } label: {
                            Text(suggestion)
                                .font(.system(size: 17, weight: .medium))
                                .padding(.horizontal, 20).padding(.vertical, 11)
                                .background(Capsule().fill(.white.opacity(0.08)))
                                .overlay(Capsule().strokeBorder(.white.opacity(0.1)))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 4)
            }
        }
        .padding(.horizontal, 72)
        .focusScope(searchScope)
    }

    // ── intent chips: the parsed sentence, editable ──────────────────────────
    private func intentChips(_ intent: SearchIntent) -> some View {
        HStack(spacing: 12) {
            ForEach(intent.mood + intent.genre.map { $0.lowercased() } + intent.tone, id: \.self) { chip in
                Button {
                    remove(chip, from: intent)
                } label: {
                    HStack(spacing: 8) {
                        Text(chip).font(.system(size: 15, weight: .semibold))
                        Image(systemName: "xmark").font(.system(size: 10, weight: .bold)).opacity(0.6)
                    }
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .background(Capsule().fill(Brand.loopFrom.opacity(0.20)))
                    .overlay(Capsule().strokeBorder(Brand.loopFrom.opacity(0.32)))
                }
                .buttonStyle(.plain)
            }
            if !intent.exclude.isEmpty {
                Text("not \(intent.exclude.joined(separator: ", "))")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Brand.alarm.opacity(0.9))
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .background(Capsule().fill(Brand.alarm.opacity(0.14)))
            }
            Text("Your words are read by your own server — the Apple TV never sends them anywhere else.")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.white.opacity(0.34))
                .padding(.leading, 10)
        }
        .padding(.horizontal, 72)
    }

    private func remove(_ chip: String, from intent: SearchIntent) {
        var edited = intent
        edited.mood.removeAll { $0 == chip }
        edited.tone.removeAll { $0 == chip }
        edited.genre.removeAll { $0.lowercased() == chip }
        intentOverride = edited
        Task { await run() }
    }

    // ── filters ──────────────────────────────────────────────────────────────
    private var filterRow: some View {
        HStack(spacing: 12) {
            filterPill("All · \(response?.hits.count ?? 0)", nil)
            filterPill("Movies · \(count(.movie))", .movie)
            filterPill("Series · \(count(.series))", .series)
            filterPill("People · \(count(.person))", .person)
            Spacer()
            Text("\(response?.interpretedBy == "server" ? "Read by your server" : "Read on this Apple TV")")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.white.opacity(0.3))
        }
        .padding(.horizontal, 72)
    }

    private func filterPill(_ label: String, _ entity: SearchEntity?) -> some View {
        Button { filter = entity } label: {
            Text(label)
                .font(.system(size: 17, weight: .semibold))
                .padding(.horizontal, 20).padding(.vertical, 10)
                .background(Capsule().fill(filter == entity ? Color.white : Color.white.opacity(0.09)))
                .foregroundStyle(filter == entity ? .black : .white)
        }
        .buttonStyle(.plain)
    }

    private func count(_ entity: SearchEntity) -> Int {
        response?.hits.filter { $0.entity == entity }.count ?? 0
    }

    // ── results ──────────────────────────────────────────────────────────────
    private func sections(_ hits: [SearchHit]) -> some View {
        VStack(alignment: .leading, spacing: 46) {
            group("Movies", hits.filter { $0.entity == .movie }) { hit in
                posterCell(hit)
            }
            group("Series", hits.filter { $0.entity == .series }) { hit in
                posterCell(hit)
            }
            group("People", hits.filter { $0.entity == .person }) { hit in
                personCell(hit)
            }
        }
    }

    @ViewBuilder
    private func group<C: View>(_ title: String, _ hits: [SearchHit],
                                @ViewBuilder cell: @escaping (SearchHit) -> C) -> some View {
        if !hits.isEmpty {
            VStack(alignment: .leading, spacing: 20) {
                HStack(alignment: .firstTextBaseline) {
                    Text(title).font(.system(size: 32, weight: .bold))
                    Spacer()
                    Text("\(hits.count) results · sorted by how well they match")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(.white.opacity(0.4))
                }
                .padding(.horizontal, 72)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 26) {
                        ForEach(hits) { hit in cell(hit) }
                    }
                    .padding(.horizontal, 72)
                    .padding(.vertical, 12)
                }
            }
        }
    }

    private func posterCell(_ hit: SearchHit) -> some View {
        Button {
            if hit.entity == .person { router.open(.person(hit.refID)) }
            else { router.open(.details(hit.refID)) }
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                ArtworkView(source: hit.artwork, seed: hit.refID, titleID: hit.refID)
                    .frame(width: 224, height: 336)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(alignment: .topTrailing) {
                        if !hit.chips.isEmpty {
                            Text(hit.chips.first!)
                                .font(.system(size: 11, weight: .heavy))
                                .padding(.horizontal, 9).padding(.vertical, 5)
                                .background(Capsule().fill(.black.opacity(0.62)))
                                .padding(10)
                        }
                    }
                Text(hit.name).font(.system(size: 19, weight: .semibold)).lineLimit(1)
                Text(hit.meta)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.white.opacity(0.42)).lineLimit(1)
                if !hit.why.isEmpty {
                    Text("Why: " + hit.why.joined(separator: ", ") +
                         (hit.of > 0 ? " · matches \(hit.matched) of \(hit.of)" : ""))
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Brand.loopTo.opacity(0.85))
                        .lineLimit(2)
                        .frame(width: 224, alignment: .leading)
                }
            }
            .frame(width: 224, alignment: .leading)
        }
        .buttonStyle(CardButtonStyle(corner: 12, scale: 1.06))
    }

    private func personCell(_ hit: SearchHit) -> some View {
        Button { router.open(.person(hit.refID)) } label: {
            VStack(spacing: 12) {
                ArtworkView(source: hit.artwork, seed: hit.refID)
                    .frame(width: 148, height: 148)
                    .clipShape(Circle())
                    .overlay(Circle().strokeBorder(.white.opacity(0.12)))
                Text(hit.name).font(.system(size: 18, weight: .semibold)).lineLimit(1)
                Text(hit.meta)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white.opacity(0.42))
                    .multilineTextAlignment(.center)
                    .frame(width: 190)
            }
            .frame(width: 190)
        }
        .buttonStyle(CardButtonStyle(corner: 74, scale: 1.06))
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Nothing matched that.")
                .font(.system(size: 30, weight: .semibold))
            Text("Try a mood — “something devastating but warm” — or a person's name.")
                .font(.system(size: 19))
                .foregroundStyle(.white.opacity(0.5))
        }
        .padding(.horizontal, 72)
        .padding(.top, 30)
    }

    /// two-way binding onto the router's query
    private var queryBinding: Binding<String> {
        Binding(get: { router.searchQuery }, set: { router.searchQuery = $0 })
    }

    // ── run ──────────────────────────────────────────────────────────────────
    private func run() async {
        if intentOverride != nil {
            response = SearchEngine.search(router.searchQuery, intentOverride: intentOverride)
        } else {
            response = await APIClient.shared.search(router.searchQuery)
        }
    }
}
