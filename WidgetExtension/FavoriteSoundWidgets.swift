import ImageIO
import SwiftUI
import WidgetKit

private struct FavoriteEntry: TimelineEntry {
    let date: Date
    let favorite: WidgetFavoriteSnapshot?
    let slot: Int
}

private struct FavoriteProvider: TimelineProvider {
    let slot: Int

    func placeholder(in context: Context) -> FavoriteEntry {
        FavoriteEntry(date: .now, favorite: nil, slot: slot)
    }

    func getSnapshot(in context: Context, completion: @escaping (FavoriteEntry) -> Void) {
        completion(FavoriteEntry(date: .now, favorite: loadFavorite(), slot: slot))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<FavoriteEntry>) -> Void) {
        let entry = FavoriteEntry(date: .now, favorite: loadFavorite(), slot: slot)
        completion(Timeline(entries: [entry], policy: .after(.now.addingTimeInterval(15 * 60))))
    }

    private func loadFavorite() -> WidgetFavoriteSnapshot? {
        guard let data = UserDefaults(suiteName: "group.com.megacode111real.wristreact")?
            .data(forKey: "widget.favoriteSounds"),
              let favorites = try? JSONDecoder().decode([WidgetFavoriteSnapshot].self, from: data) else {
            return nil
        }
        return favorites.first { $0.slot == slot }
    }
}

private struct FavoriteWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: FavoriteEntry

    var body: some View {
        Group {
            if let favorite = entry.favorite {
                content(favorite)
            } else {
                emptyContent
            }
        }
        .widgetURL(entry.favorite?.deepLink ?? URL(string: "wristreact://settings/favorites"))
        .containerBackground(for: .widget) {
            Color(red: 0.055, green: 0.085, blue: 0.15)
        }
    }

    @ViewBuilder
    private func content(_ favorite: WidgetFavoriteSnapshot) -> some View {
        switch family {
        case .accessoryCircular:
            VStack(spacing: 2) {
                icon(for: favorite)
                    .frame(width: 23, height: 23)
                Text(favorite.name)
                    .font(.system(size: 8, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .accessoryInline:
            Label(favorite.name, systemImage: "waveform")
                .lineLimit(1)
        default:
            HStack(spacing: 8) {
                icon(for: favorite)
                    .frame(width: 34, height: 34)
                VStack(alignment: .leading, spacing: 2) {
                    Text(favorite.name)
                        .font(.system(size: 12, weight: .bold))
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)
                    Text("Favourite \(entry.slot)")
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Image(systemName: "play.fill")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.blue)
            }
            .padding(.horizontal, 3)
        }
    }

    @ViewBuilder
    private func icon(for favorite: WidgetFavoriteSnapshot) -> some View {
        if let container = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.com.megacode111real.wristreact") {
            let url = container.appendingPathComponent("WidgetAssets", isDirectory: true)
                .appendingPathComponent(favorite.iconFilename)
            if let source = CGImageSourceCreateWithURL(url as CFURL, nil),
               let cgImage = CGImageSourceCreateImageAtIndex(source, 0, nil) {
                Image(decorative: cgImage, scale: 1)
                    .resizable()
                    .scaledToFit()
            } else {
                fallbackIcon
            }
        } else {
            fallbackIcon
        }
    }

    private var fallbackIcon: some View {
        Image(systemName: "waveform")
            .resizable()
            .scaledToFit()
            .foregroundStyle(.blue)
            .padding(4)
    }

    private var emptyContent: some View {
        VStack(spacing: 3) {
            Image(systemName: "star")
                .font(.system(size: 17, weight: .medium))
            Text("Set Favourite \(entry.slot)")
                .font(.system(size: 9, weight: .semibold))
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct FavoriteSoundWidget: Widget {
    let slot: Int

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "wristReact.favorite.\(slot)", provider: FavoriteProvider(slot: slot)) { entry in
            FavoriteWidgetView(entry: entry)
        }
        .configurationDisplayName("Favourite Sound \(slot)")
        .description("Plays your number \(slot) favourite sound.")
        .supportedFamilies([.accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

@main
struct wristReactWidgets: WidgetBundle {
    var body: some Widget {
        FavoriteSoundWidget(slot: 1)
        FavoriteSoundWidget(slot: 2)
        FavoriteSoundWidget(slot: 3)
        FavoriteSoundWidget(slot: 4)
        FavoriteSoundWidget(slot: 5)
        FavoriteSoundWidget(slot: 6)
    }
}
