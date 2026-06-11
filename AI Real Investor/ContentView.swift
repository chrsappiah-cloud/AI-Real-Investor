import Charts
import Foundation
import SwiftData
import SwiftUI

private enum WorkspaceSection: String, CaseIterable, Identifiable {
    case dashboard = "Dashboard"
    case portfolio = "Portfolio"
    case pipeline = "Deal Pipeline"
    case strategy = "Strategy Lab"
    case sync = "Sync"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .dashboard: "chart.xyaxis.line"
        case .portfolio: "building.2"
        case .pipeline: "tray.full"
        case .strategy: "sparkles"
        case .sync: "icloud.and.arrow.up"
        }
    }

    static var launchDefault: WorkspaceSection {
        guard let index = ProcessInfo.processInfo.arguments.firstIndex(of: "--section") else {
            return .dashboard
        }

        let nextIndex = ProcessInfo.processInfo.arguments.index(after: index)
        guard ProcessInfo.processInfo.arguments.indices.contains(nextIndex) else {
            return .dashboard
        }

        let requested = ProcessInfo.processInfo.arguments[nextIndex]
            .lowercased()
            .replacingOccurrences(of: "-", with: " ")

        return allCases.first { $0.rawValue.lowercased() == requested } ?? .dashboard
    }
}

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \InvestorProfile.createdAt) private var profiles: [InvestorProfile]
    @Query(sort: \PortfolioHolding.marketValue, order: .reverse) private var holdings: [PortfolioHolding]
    @Query(sort: \DealOpportunity.createdAt, order: .reverse) private var deals: [DealOpportunity]
    @Query(sort: \StrategyDraft.createdAt, order: .reverse) private var drafts: [StrategyDraft]
    @Query private var checkpoints: [SyncCheckpoint]
    @State private var selectedSection: WorkspaceSection?
    @State private var strategyMode = StrategyMode.investmentCommittee

    init() {
        _selectedSection = State(initialValue: WorkspaceSection.launchDefault)
    }

    private var profile: InvestorProfile? { profiles.first }
    private var checkpoint: SyncCheckpoint? { checkpoints.first }
    private var portfolioValue: Double { holdings.map(\.marketValue).reduce(0, +) }
    private var portfolioDebt: Double { holdings.map(\.debtBalance).reduce(0, +) }
    private var portfolioNOI: Double { holdings.map(\.noi).reduce(0, +) }
    private var leverageRatio: Double {
        guard portfolioValue > 0 else { return 0 }
        return portfolioDebt / portfolioValue * 100
    }
    private var averageOccupancy: Double {
        guard !holdings.isEmpty else { return 0 }
        return holdings.map(\.occupancy).reduce(0, +) / Double(holdings.count)
    }
    private var strongestDeal: DealOpportunity? {
        deals.max { lhs, rhs in
            DealScoringEngine.score(deal: lhs, profile: profile).score < DealScoringEngine.score(deal: rhs, profile: profile).score
        }
    }
    private var navigationTitleText: String { selectedSection?.rawValue ?? "Dashboard" }

    var body: some View {
        NavigationSplitView {
            List(selection: $selectedSection) {
                Section("AI Real Investor") {
                    ForEach(WorkspaceSection.allCases) { section in
                        Label(section.rawValue, systemImage: section.systemImage)
                            .tag(Optional(section))
                    }
                }

                if let profile {
                    Section("Mandate") {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(profile.firmName)
                                .font(.headline)
                                .foregroundStyle(InvestorTheme.primaryText)
                            Text("\(profile.role) | IRR \(profile.targetIRR.formatted(.number.precision(.fractionLength(1))))% | \(profile.targetEquityMultiple.formatted(.number.precision(.fractionLength(2))))x")
                                .font(.caption)
                                .foregroundStyle(InvestorTheme.secondaryText)
                        }
                        .padding(.vertical, 6)
                    }
                }
            }
            .navigationTitle("AI Real Investor")
            .scrollContentBackground(.hidden)
            .background(InvestorTheme.pageBackground)
        } detail: {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header

                    switch selectedSection ?? .dashboard {
                    case .dashboard:
                        dashboard
                    case .portfolio:
                        portfolioView
                    case .pipeline:
                        pipelineView
                    case .strategy:
                        strategyLab
                    case .sync:
                        syncView
                    }
                }
                .padding()
                .frame(maxWidth: 1180, alignment: .leading)
            }
            .background(InvestorTheme.pageBackground)
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(navigationTitleText)
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(InvestorTheme.primaryText)
                }
            }
            .toolbarBackground(InvestorTheme.navigationBarFill, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.light, for: .navigationBar)
        }
        .tint(InvestorTheme.seaBlue)
        .preferredColorScheme(.light)
        .task { seedIfNeeded() }
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: "building.columns.fill")
                .font(.title2)
                .foregroundStyle(.white)
                .frame(width: 48, height: 48)
                .background(InvestorTheme.iconGradient, in: RoundedRectangle(cornerRadius: 8, style: .continuous))

            VStack(alignment: .leading, spacing: 8) {
                Text(profile?.firmName ?? "AI Real Investor")
                    .font(.largeTitle.bold())
                    .foregroundStyle(InvestorTheme.primaryText)
                Text(profile?.investmentThesis ?? "Portfolio monitoring, deal pipeline review, strategy generation, and Apple-native backup.")
                    .font(.subheadline)
                    .foregroundStyle(InvestorTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()

            if let checkpoint {
                StatusBadge(text: checkpoint.state, systemImage: "icloud")
            }
        }
        .padding(16)
        .background(InvestorTheme.headerFill, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(InvestorTheme.hairline, lineWidth: 1)
        }
    }

    private var dashboard: some View {
        VStack(alignment: .leading, spacing: 16) {
            LazyVGrid(columns: metricColumns, spacing: 12) {
                MetricCard(title: "Portfolio value", value: portfolioValue.currencyText, trend: "\(holdings.count) assets", systemImage: "building.2")
                MetricCard(title: "Net operating income", value: portfolioNOI.currencyText, trend: "Annualized monitor", systemImage: "chart.line.uptrend.xyaxis")
                MetricCard(title: "Leverage", value: "\(leverageRatio.formatted(.number.precision(.fractionLength(1))))%", trend: "Debt / value", systemImage: "scalemass")
                MetricCard(title: "Occupancy", value: "\(averageOccupancy.formatted(.number.precision(.fractionLength(1))))%", trend: "Portfolio average", systemImage: "person.3")
            }

            HStack(alignment: .top, spacing: 14) {
                portfolioChart
                if let strongestDeal {
                    DealScoreCard(deal: strongestDeal, profile: profile)
                }
            }

            actionQueue
        }
    }

    private var portfolioView: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionTitle(title: "Portfolio Monitoring", systemImage: "building.2.crop.circle")

            ForEach(holdings) { holding in
                HoldingRow(holding: holding)
            }
        }
        .surface()
    }

    private var pipelineView: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionTitle(title: "Deal Pipeline Review", systemImage: "tray.full")

            ForEach(deals) { deal in
                DealPipelineRow(deal: deal, score: DealScoringEngine.score(deal: deal, profile: profile))
            }
        }
        .surface()
    }

    private var strategyLab: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionTitle(title: "Strategy Generation", systemImage: "sparkles")

            Picker("Mode", selection: $strategyMode) {
                ForEach(StrategyMode.allCases) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .pickerStyle(.segmented)

            let prompt = StrategyPromptFactory.prompt(
                mode: strategyMode,
                profile: profile,
                holdings: holdings,
                deals: deals
            )

            VStack(alignment: .leading, spacing: 10) {
                Text("Production prompt")
                    .font(.subheadline.bold())
                    .foregroundStyle(InvestorTheme.primaryText)
                Text(prompt)
                    .font(.callout)
                    .foregroundStyle(InvestorTheme.secondaryText)
                    .textSelection(.enabled)
            }
            .insetSurface()

            Button {
                let draft = StrategyDraft(
                    title: "\(strategyMode.rawValue) - \(Date().formatted(date: .abbreviated, time: .shortened))",
                    mode: strategyMode.rawValue,
                    prompt: prompt,
                    generatedSummary: StrategyPromptFactory.summary(for: prompt, mode: strategyMode)
                )
                modelContext.insert(draft)
                try? modelContext.save()
            } label: {
                Label("Generate reviewed draft", systemImage: "doc.badge.plus")
            }
            .buttonStyle(PrimaryButtonStyle())

            if !drafts.isEmpty {
                Text("Draft queue")
                    .font(.subheadline.bold())
                    .foregroundStyle(InvestorTheme.primaryText)
                ForEach(drafts.prefix(4)) { draft in
                    DraftRow(draft: draft)
                }
            }
        }
        .surface()
    }

    private var syncView: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionTitle(title: "Backup and Sync", systemImage: "icloud.and.arrow.up")

            if let checkpoint {
                LabeledContent("State", value: checkpoint.state)
                LabeledContent("Scope", value: checkpoint.deviceScope)
                LabeledContent("Last backup", value: checkpoint.lastBackupAt.formatted(date: .abbreviated, time: .shortened))
                Text(checkpoint.note)
                    .font(.callout)
                    .foregroundStyle(InvestorTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(alignment: .leading, spacing: 8) {
                GovernanceLine(text: "Configure CloudKit container identifiers before production backup.")
                GovernanceLine(text: "Add auth, RBAC, audit logging, and secrets management before institutional deployment.")
                GovernanceLine(text: "Keep AI outputs reviewable, sourced, and committee-approved.")
                GovernanceLine(text: "Move long-running extraction/scoring jobs to Vapor queues.")
            }
            .insetSurface()
        }
        .surface()
    }

    private var portfolioChart: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Exposure by asset")
                .font(.subheadline.bold())
                .foregroundStyle(InvestorTheme.primaryText)

            Chart(holdings) { holding in
                BarMark(
                    x: .value("Value", holding.marketValue),
                    y: .value("Asset", holding.name)
                )
                .foregroundStyle(by: .value("Class", holding.assetClass))
            }
            .chartLegend(.visible)
            .chartXAxis {
                AxisMarks(position: .bottom) {
                    AxisGridLine()
                        .foregroundStyle(InvestorTheme.hairline)
                    AxisValueLabel()
                        .foregroundStyle(InvestorTheme.secondaryText)
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading) {
                    AxisValueLabel()
                        .foregroundStyle(InvestorTheme.primaryText)
                }
            }
            .frame(minHeight: 240)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .surface()
    }

    private var actionQueue: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "Priority Actions", systemImage: "checklist")
            ForEach(holdings.sorted { $0.riskScore > $1.riskScore }.prefix(3)) { holding in
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: holding.riskScore > 40 ? "exclamationmark.triangle.fill" : "checkmark.shield.fill")
                        .foregroundStyle(holding.riskScore > 40 ? InvestorTheme.warning : InvestorTheme.emerald)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(holding.name)
                            .font(.subheadline.bold())
                            .foregroundStyle(InvestorTheme.primaryText)
                        Text(holding.nextAction)
                            .font(.caption)
                            .foregroundStyle(InvestorTheme.secondaryText)
                    }
                }
                .insetSurface()
            }
        }
        .surface()
    }

    private var metricColumns: [GridItem] {
        [GridItem(.adaptive(minimum: 180), spacing: 12)]
    }

    private func seedIfNeeded() {
        guard profiles.isEmpty, holdings.isEmpty, deals.isEmpty else { return }
        InvestorSampleData.insert(into: modelContext)
        try? modelContext.save()
    }
}

private enum InvestorTheme {
    static let primaryText = Color(red: 0.10, green: 0.11, blue: 0.13)
    static let secondaryText = Color(red: 0.24, green: 0.30, blue: 0.33)
    static let graphite = Color(red: 0.08, green: 0.12, blue: 0.14)
    static let silver = Color(red: 0.80, green: 0.87, blue: 0.88)
    static let diamond = Color(red: 0.98, green: 0.99, blue: 1.0)
    static let seaBlue = Color(red: 0.03, green: 0.45, blue: 0.61)
    static let deepSea = Color(red: 0.02, green: 0.23, blue: 0.34)
    static let aqua = Color(red: 0.18, green: 0.72, blue: 0.78)
    static let emerald = Color(red: 0.00, green: 0.48, blue: 0.32)
    static let softEmerald = Color(red: 0.24, green: 0.72, blue: 0.53)
    static let bronze = Color(red: 0.62, green: 0.39, blue: 0.19)
    static let warmBronze = Color(red: 0.78, green: 0.56, blue: 0.32)
    static let teal = Color(red: 0.02, green: 0.42, blue: 0.42)
    static let indigo = Color(red: 0.16, green: 0.24, blue: 0.44)
    static let warning = Color(red: 0.76, green: 0.45, blue: 0.10)
    static let hairline = seaBlue.opacity(0.16)

    static let pageBackground = LinearGradient(
        colors: [
            Color(red: 0.90, green: 0.97, blue: 0.98),
            diamond,
            Color(red: 0.88, green: 0.96, blue: 0.93)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let cardFill = LinearGradient(
        colors: [
            diamond.opacity(0.98),
            Color(red: 0.90, green: 0.97, blue: 0.97).opacity(0.90),
            Color(red: 0.94, green: 0.98, blue: 0.95).opacity(0.82)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let headerFill = LinearGradient(
        colors: [
            diamond,
            seaBlue.opacity(0.13),
            softEmerald.opacity(0.18),
            warmBronze.opacity(0.20)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let navigationBarFill = Color(red: 0.90, green: 0.97, blue: 0.98)

    static let bronzeGradient = LinearGradient(
        colors: [warmBronze, bronze],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let iconGradient = LinearGradient(
        colors: [seaBlue, emerald, bronze],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

private struct SectionTitle: View {
    let title: String
    let systemImage: String

    var body: some View {
        Label(title, systemImage: systemImage)
            .font(.headline)
            .foregroundStyle(InvestorTheme.primaryText)
    }
}

private struct StatusBadge: View {
    let text: String
    let systemImage: String

    var body: some View {
        Label(text, systemImage: systemImage)
            .font(.caption.bold())
            .foregroundStyle(InvestorTheme.emerald)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(Color.white.opacity(0.80), in: Capsule())
            .overlay {
                Capsule().stroke(InvestorTheme.seaBlue.opacity(0.24), lineWidth: 1)
            }
    }
}

private struct MetricCard: View {
    let title: String
    let value: String
    let trend: String
    let systemImage: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: systemImage)
                .font(.headline)
                .foregroundStyle(InvestorTheme.seaBlue)
            Text(title)
                .font(.caption)
                .foregroundStyle(InvestorTheme.secondaryText)
            Text(value)
                .font(.title3.bold())
                .foregroundStyle(InvestorTheme.primaryText)
                .lineLimit(1)
                .minimumScaleFactor(0.74)
            Text(trend)
                .font(.caption2)
                .foregroundStyle(InvestorTheme.secondaryText)
        }
        .frame(maxWidth: .infinity, minHeight: 116, alignment: .leading)
        .surface()
    }
}

private struct HoldingRow: View {
    let holding: PortfolioHolding

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "building.2")
                .foregroundStyle(InvestorTheme.emerald)
                .frame(width: 34, height: 34)
                .background(InvestorTheme.softEmerald.opacity(0.16), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(holding.name)
                        .font(.headline)
                        .foregroundStyle(InvestorTheme.primaryText)
                    Spacer()
                    Text(holding.marketValue.currencyText)
                        .font(.subheadline.bold())
                        .foregroundStyle(InvestorTheme.primaryText)
                }

                Text("\(holding.market) | \(holding.assetClass) | Occupancy \(holding.occupancy.formatted(.number.precision(.fractionLength(1))))% | NOI \(holding.noi.currencyText)")
                    .font(.caption)
                    .foregroundStyle(InvestorTheme.secondaryText)

                Text(holding.nextAction)
                    .font(.caption)
                    .foregroundStyle(InvestorTheme.secondaryText)
            }
        }
        .insetSurface()
    }
}

private struct DealPipelineRow: View {
    let deal: DealOpportunity
    let score: DealScore

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(deal.name)
                        .font(.headline)
                        .foregroundStyle(InvestorTheme.primaryText)
                    Text("\(deal.market) | \(deal.assetClass) | \(deal.stage)")
                        .font(.caption)
                        .foregroundStyle(InvestorTheme.secondaryText)
                }
                Spacer()
                ScorePill(score: score)
            }

            Text(deal.thesis)
                .font(.callout)
                .foregroundStyle(InvestorTheme.secondaryText)

            HStack {
                MiniFact(title: "IRR", value: "\(deal.projectedIRR.formatted(.number.precision(.fractionLength(1))))%")
                MiniFact(title: "Multiple", value: "\(deal.equityMultiple.formatted(.number.precision(.fractionLength(2))))x")
                MiniFact(title: "Cap", value: "\(deal.capRate.formatted(.number.precision(.fractionLength(1))))%")
                MiniFact(title: "LTV", value: "\(deal.leverage.formatted(.number.precision(.fractionLength(0))))%")
            }

            Text(score.recommendation)
                .font(.caption)
                .foregroundStyle(InvestorTheme.primaryText)
        }
        .insetSurface()
    }
}

private struct DealScoreCard: View {
    let deal: DealOpportunity
    let profile: InvestorProfile?

    private var score: DealScore {
        DealScoringEngine.score(deal: deal, profile: profile)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "Top Deal", systemImage: "star.circle")
            Text(deal.name)
                .font(.title3.bold())
                .foregroundStyle(InvestorTheme.primaryText)
            ScorePill(score: score)
            Text(score.recommendation)
                .font(.callout)
                .foregroundStyle(InvestorTheme.secondaryText)
            ForEach(score.risks, id: \.self) { risk in
                Label(risk, systemImage: "exclamationmark.triangle")
                    .font(.caption)
                    .foregroundStyle(InvestorTheme.warning)
            }
        }
        .frame(maxWidth: 360, alignment: .leading)
        .surface()
    }
}

private struct ScorePill: View {
    let score: DealScore

    var body: some View {
        Text("\(score.score) | \(score.label)")
            .font(.caption.bold())
            .foregroundStyle(score.score >= 70 ? InvestorTheme.emerald : InvestorTheme.warning)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Color.white.opacity(0.74), in: Capsule())
            .overlay {
                Capsule().stroke((score.score >= 70 ? InvestorTheme.emerald : InvestorTheme.warning).opacity(0.34), lineWidth: 1)
            }
    }
}

private struct MiniFact: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(InvestorTheme.secondaryText)
            Text(value)
                .font(.caption.bold())
                .foregroundStyle(InvestorTheme.primaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct DraftRow: View {
    let draft: StrategyDraft

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(draft.title)
                    .font(.subheadline.bold())
                    .foregroundStyle(InvestorTheme.primaryText)
                Spacer()
                if draft.requiresReview {
                    StatusBadge(text: "Review", systemImage: "person.badge.shield.checkmark")
                }
            }
            Text(draft.generatedSummary)
                .font(.caption)
                .foregroundStyle(InvestorTheme.secondaryText)
        }
        .insetSurface()
    }
}

private struct GovernanceLine: View {
    let text: String

    var body: some View {
        Label(text, systemImage: "checkmark.shield")
            .font(.caption)
            .foregroundStyle(InvestorTheme.secondaryText)
    }
}

private struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(InvestorTheme.iconGradient, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}

private extension View {
    func surface() -> some View {
        self
            .padding(14)
            .background(InvestorTheme.cardFill, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(InvestorTheme.hairline, lineWidth: 1)
            }
            .shadow(color: InvestorTheme.graphite.opacity(0.06), radius: 12, x: 0, y: 8)
            .shadow(color: InvestorTheme.seaBlue.opacity(0.05), radius: 22, x: 0, y: 14)
    }

    func insetSurface() -> some View {
        self
            .padding(12)
            .background(Color.white.opacity(0.62), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(InvestorTheme.silver.opacity(0.42), lineWidth: 1)
            }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [
            InvestorProfile.self,
            PortfolioHolding.self,
            DealOpportunity.self,
            StrategyDraft.self,
            SyncCheckpoint.self
        ], inMemory: true)
}
