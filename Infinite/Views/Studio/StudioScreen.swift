import SwiftUI

struct StudioScreen: View {
    var studioID: String
    @State private var detail: StudioDetail?
    @State private var sort = "Recent"
    @EnvironmentObject private var router: Router

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            if let detail {
                VStack(alignment: .leading, spacing: 40) {
                    HStack(alignment: .center, spacing: 40) {
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .fill(LinearGradient(colors: [Brand.graphite, Brand.obsidian],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing))
                            .frame(width: 240, height: 160)
                            .overlay(InfiniteMark(treatment: .interlock)
                                .frame(width: 92, height: 46).opacity(0.55))
                            .overlay(RoundedRectangle(cornerRadius: 22)
                                .strokeBorder(.white.opacity(0.1)))

                        VStack(alignment: .leading, spacing: 12) {
                            Text("STUDIO").font(.system(size: 13, weight: .heavy)).tracking(3.2)
                                .foregroundStyle(Theme.current.accent)
                            Text(detail.studio.name).font(.system(size: 58, weight: .bold))
                            if let founded = detail.studio.founded {
                                Text("Founded \(founded)").font(.system(size: 17, weight: .medium))
                                    .foregroundStyle(.white.opacity(0.5))
                            }
                            Text(detail.studio.about)
                                .font(.system(size: 20))
                                .foregroundStyle(.white.opacity(0.7))
                                .frame(maxWidth: 940, alignment: .leading)
                        }
                        Spacer()
                    }
                    .padding(.horizontal, Metrics.sidePad)

                    HStack(spacing: 14) {
                        Text("\(detail.catalog.count) titles in your library")
                            .font(.system(size: 17, weight: .medium))
                            .foregroundStyle(.white.opacity(0.45))
                        Spacer()
                        ForEach(["Recent", "A–Z", "Rating"], id: \.self) { option in
                            Button { sort = option } label: {
                                Text(option)
                                    .font(.system(size: 16, weight: .semibold))
                                    .padding(.horizontal, 18).padding(.vertical, 9)
                                    .background(Capsule().fill(sort == option ? Color.white : Color.white.opacity(0.1)))
                                    .foregroundStyle(sort == option ? .black : .white)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, Metrics.sidePad)

                    LazyVGrid(columns: Array(repeating: GridItem(.fixed(Theme.current.posterWidth), spacing: 26),
                                             count: 5), spacing: 34) {
                        ForEach(sorted(detail.catalog)) { item in
                            PosterCard(item: item, width: Theme.current.posterWidth) {
                                router.open(.details(item.id))
                            }
                        }
                    }
                    .padding(.horizontal, Metrics.sidePad)

                    if !detail.people.isEmpty {
                        RailView(title: "People", subtitle: "Who works here") {
                            ForEach(detail.people) { person in
                                PersonCard(person: person) { router.open(.person(person.id)) }
                            }
                        }
                    }
                }
                .padding(.top, 150)
                .padding(.bottom, 100)
            }
        }
        .task(id: studioID) { detail = await APIClient.shared.studio(studioID) }
    }

    private func sorted(_ items: [MediaItem]) -> [MediaItem] {
        switch sort {
        case "A–Z": return items.sorted { $0.name < $1.name }
        case "Rating": return items.sorted { ($0.scores.values.max() ?? 0) > ($1.scores.values.max() ?? 0) }
        default: return items.sorted { $0.year > $1.year }
        }
    }
}
