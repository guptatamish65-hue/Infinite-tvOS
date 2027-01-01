import SwiftUI

// ─────────────────────────────────────────────────────────────────────────────
//  A person's page. Reachable from every cast card, every crew chip, every
//  search result and every studio roster — one destination, four entrances.
// ─────────────────────────────────────────────────────────────────────────────

struct PersonScreen: View {
    var personID: String
    @State private var detail: PersonDetail?
    @State private var filter = "All"
    @EnvironmentObject private var router: Router

    private let filters = ["All", "Movies", "TV", "Crew"]

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            if let detail {
                VStack(alignment: .leading, spacing: 40) {
                    HStack(alignment: .top, spacing: 44) {
                        ArtworkView(source: detail.person.portrait, seed: detail.person.id)
                            .frame(width: 300, height: 300)
                            .clipShape(Circle())
                            .shadow(color: .black.opacity(0.5), radius: 30, y: 16)
                            .overlay(Circle().strokeBorder(.white.opacity(0.12)))

                        VStack(alignment: .leading, spacing: 16) {
                            Text(detail.person.role.uppercased())
                                .font(.system(size: 13, weight: .heavy)).tracking(3.2)
                                .foregroundStyle(Theme.current.accent)
                            Text(detail.person.name)
                                .font(.system(size: 62, weight: .bold))
                            HStack(spacing: 14) {
                                if let year = detail.person.birthYear { Text("b. \(year)") }
                                if let place = detail.person.birthPlace { Text(place) }
                                Text("\(detail.person.creditCount) credits")
                            }
                            .font(.system(size: 17, weight: .medium))
                            .foregroundStyle(.white.opacity(0.5))

                            Text(detail.person.bio)
                                .font(.system(size: 21))
                                .lineSpacing(6)
                                .foregroundStyle(.white.opacity(0.72))
                                .frame(maxWidth: 1000, alignment: .leading)
                                .padding(.top, 8)

                            HStack(spacing: 12) {
                                Pill(text: "\(detail.person.ownedCount) in your library",
                                     tint: Brand.signal.opacity(0.2))
                                ForEach(detail.person.knownFor.prefix(2), id: \.self) { title in
                                    Pill(text: title, tint: .white.opacity(0.12))
                                }
                            }
                            .padding(.top, 4)
                        }
                    }
                    .padding(.horizontal, Metrics.sidePad)

                    HStack(spacing: 12) {
                        ForEach(filters, id: \.self) { f in
                            Button { filter = f } label: {
                                Text(f)
                                    .font(.system(size: 17, weight: .semibold))
                                    .padding(.horizontal, 20).padding(.vertical, 10)
                                    .background(Capsule().fill(filter == f ? Color.white : Color.white.opacity(0.1)))
                                    .foregroundStyle(filter == f ? .black : .white)
                            }
                            .buttonStyle(.plain)
                        }
                        Spacer()
                    }
                    .padding(.horizontal, Metrics.sidePad)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 26) {
                            ForEach(credits(detail)) { item in
                                PosterCard(item: item, width: Theme.current.posterWidth) {
                                    router.open(.details(item.id))
                                }
                            }
                        }
                        .padding(.horizontal, Metrics.sidePad)
                        .padding(.vertical, 12)
                    }

                    if !detail.relatedPeople.isEmpty {
                        RailView(title: "Related people", subtitle: "Worked together") {
                            ForEach(detail.relatedPeople) { person in
                                PersonCard(person: person) { router.open(.person(person.id)) }
                            }
                        }
                    }

                    if !detail.studios.isEmpty {
                        RailView(title: "Studios", subtitle: nil) {
                            ForEach(detail.studios) { studio in
                                Button { router.open(.studio(studio.id)) } label: {
                                    VStack(alignment: .leading, spacing: 12) {
                                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                                            .fill(LinearGradient(colors: [Brand.graphite, Brand.obsidian],
                                                                 startPoint: .topLeading, endPoint: .bottomTrailing))
                                            .frame(width: 360, height: 180)
                                            .overlay(InfiniteMark(treatment: .lemniscate)
                                                .frame(width: 96, height: 48).opacity(0.5))
                                            .overlay(RoundedRectangle(cornerRadius: 16)
                                                .strokeBorder(.white.opacity(0.1)))
                                        Text(studio.name).font(.system(size: 19, weight: .semibold))
                                    }
                                }
                                .buttonStyle(CardButtonStyle(corner: 16, scale: 1.04))
                            }
                        }
                    }
                }
                .padding(.top, 150)
                .padding(.bottom, 100)
            }
        }
        .task(id: personID) {
            detail = await APIClient.shared.person(personID)
        }
    }

    private func credits(_ detail: PersonDetail) -> [MediaItem] {
        switch filter {
        case "Movies": return detail.credits.filter { $0.kind == .movie }
        case "TV": return detail.credits.filter { $0.kind == .series }
        case "Crew": return detail.credits
        default: return detail.credits
        }
    }
}
