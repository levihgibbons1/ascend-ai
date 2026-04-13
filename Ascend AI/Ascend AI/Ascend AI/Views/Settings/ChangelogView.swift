import SwiftUI

private struct ChangelogEntry {
    let version: String
    let date: String
    let notes: [String]
}

private let changelogEntries: [ChangelogEntry] = [
    ChangelogEntry(
        version: "1.0.0",
        date: "Apr 13, 2026",
        notes: [
            "Initial launch",
            "AI-powered facial analysis using GPT-4o Vision",
            "Personalized daily improvement routines",
            "Progress tracking with streaks and history",
            "Achievement system with milestones",
            "Score sparkline and monthly trends"
        ]
    )
]

struct ChangelogView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            Theme.Colors.background.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 0) {
                    header
                    entriesFeed
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 32)
            }
        }
        .presentationDragIndicator(.visible)
    }

    private var header: some View {
        HStack {
            Text("What's New")
                .font(Theme.Typography.headingLarge())
                .fontWeight(.heavy)
                .foregroundColor(Theme.Colors.textPrimary)
            Spacer()
            Button(action: { dismiss() }) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 24))
                    .foregroundColor(Theme.Colors.textTertiary)
            }
        }
        .padding(.top, 20)
        .padding(.bottom, 24)
    }

    private var entriesFeed: some View {
        VStack(spacing: 16) {
            ForEach(changelogEntries, id: \.version) { entry in
                entryCard(entry)
            }
        }
    }

    private func entryCard(_ entry: ChangelogEntry) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 10) {
                Text("v\(entry.version)")
                    .font(Theme.Typography.headingMedium())
                    .foregroundColor(Theme.Colors.textPrimary)
                Text(entry.date)
                    .font(Theme.Typography.caption())
                    .foregroundColor(Theme.Colors.textTertiary)
                    .padding(.top, 1)
            }
            VStack(alignment: .leading, spacing: 8) {
                ForEach(entry.notes, id: \.self) { note in
                    HStack(alignment: .top, spacing: 10) {
                        Text("✦")
                            .font(Theme.Typography.bodySmall())
                            .foregroundColor(Theme.Colors.accent)
                        Text(note)
                            .font(Theme.Typography.bodySmall())
                            .foregroundColor(Theme.Colors.textSecondary)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(Theme.Colors.surface)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card))
    }
}

#Preview {
    ChangelogView()
}
