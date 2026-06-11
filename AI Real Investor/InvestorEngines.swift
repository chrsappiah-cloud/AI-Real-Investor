import Foundation
import SwiftData

struct DealScore: Equatable {
    let score: Int
    let label: String
    let recommendation: String
    let risks: [String]
}

enum DealScoringEngine {
    static func score(
        deal: DealOpportunity,
        profile: InvestorProfile?
    ) -> DealScore {
        var points = 0
        var risks: [String] = []

        if let profile {
            points += deal.projectedIRR >= profile.targetIRR ? 20 : 8
            points += deal.equityMultiple >= profile.targetEquityMultiple ? 16 : 6
            if deal.askingPrice > profile.maxDealSize {
                risks.append("Deal size exceeds mandate.")
                points -= 10
            }
        } else {
            points += 12
        }

        points += deal.capRate >= 5.5 ? 14 : 7
        points += deal.leverage <= 65 ? 14 : 4
        points += min(max(deal.sponsorQuality, 0), 10) * 2
        points += min(max(deal.dataConfidence, 0), 10)

        if deal.leverage > 70 { risks.append("Leverage is above committee guardrail.") }
        if deal.dataConfidence < 6 { risks.append("Underwriting data confidence is weak.") }
        if deal.sponsorQuality < 6 { risks.append("Sponsor quality requires deeper diligence.") }

        let bounded = min(max(points, 0), 100)
        let label: String
        let recommendation: String

        switch bounded {
        case 80...100:
            label = "Prime"
            recommendation = "Advance to investment committee with sensitivity cases."
        case 60..<80:
            label = "Watchlist"
            recommendation = "Continue underwriting and resolve risk items before committee."
        case 40..<60:
            label = "Speculative"
            recommendation = "Hold until pricing, data quality, or sponsor terms improve."
        default:
            label = "Reject"
            recommendation = "Do not proceed unless the thesis changes materially."
        }

        return DealScore(score: bounded, label: label, recommendation: recommendation, risks: risks)
    }
}

enum StrategyPromptFactory {
    static func prompt(
        mode: StrategyMode,
        profile: InvestorProfile?,
        holdings: [PortfolioHolding],
        deals: [DealOpportunity]
    ) -> String {
        let investor = profile.map {
            "\($0.firmName), \($0.role), target IRR \($0.targetIRR.formatted(.number.precision(.fractionLength(1))))%, equity multiple \($0.targetEquityMultiple.formatted(.number.precision(.fractionLength(2))))x"
        } ?? "Unassigned investor profile"
        let exposure = holdings
            .sorted { $0.marketValue > $1.marketValue }
            .prefix(4)
            .map { "\($0.name) in \($0.market), \($0.assetClass), value \($0.marketValue.currencyText), occupancy \($0.occupancy.formatted(.number.precision(.fractionLength(1))))%" }
            .joined(separator: "; ")
        let pipeline = deals
            .sorted { $0.projectedIRR > $1.projectedIRR }
            .prefix(4)
            .map { "\($0.name), \($0.stage), IRR \($0.projectedIRR.formatted(.number.precision(.fractionLength(1))))%, cap \($0.capRate.formatted(.number.precision(.fractionLength(1))))%" }
            .joined(separator: "; ")

        switch mode {
        case .investmentCommittee:
            return """
            Draft an investment committee memo for \(investor).
            Portfolio context: \(exposure).
            Pipeline context: \(pipeline).
            Include thesis, market evidence, base/downside/upside cases, capital stack, decision asks, diligence gaps, governance notes, and human approval checkpoints.
            """
        case .dealScreen:
            return """
            Screen the current acquisition pipeline for \(investor).
            Compare each deal against mandate, projected IRR, equity multiple, leverage, cap rate, sponsor quality, and data confidence.
            Output a ranked shortlist, reject list, and diligence questions.
            Pipeline: \(pipeline).
            """
        case .portfolioStrategy:
            return """
            Produce a portfolio strategy review for \(investor).
            Use holdings: \(exposure).
            Identify concentration risk, rent-growth opportunity, refinancing pressure, asset-management actions, and capital recycling candidates.
            """
        case .assetManagement:
            return """
            Create an asset-management action plan for \(investor).
            Use holdings: \(exposure).
            Prioritize occupancy recovery, NOI growth, capex timing, tenant risk, valuation protection, and reporting cadence.
            """
        case .documentExtraction:
            return """
            Extract structured fields from real-estate documents for \(investor).
            Return property, tenant, lease dates, rent, renewal options, debt terms, covenants, capex obligations, confidence scores, source references, and fields requiring human review.
            """
        }
    }

    static func summary(for prompt: String, mode: StrategyMode) -> String {
        "Draft generated for \(mode.rawValue). Review assumptions, attach source documents, verify calculations, and approve before investor distribution."
    }
}

enum InvestorSampleData {
    static func insert(into context: ModelContext) {
        let profile = InvestorProfile(
            name: "Christopher Appiah-Thompson",
            firmName: "AI Real Investor",
            role: InvestorRole.principal.rawValue,
            investmentThesis: "Acquire resilient assets where AI-assisted underwriting can identify rent gaps, operating inefficiency, and defensible long-term demand.",
            targetIRR: 14,
            targetEquityMultiple: 1.8,
            maxDealSize: 25_000_000
        )
        context.insert(profile)

        [
            PortfolioHolding(
                name: "Harbour Medical Suites",
                market: "Brisbane",
                assetClass: AssetClass.office.rawValue,
                marketValue: 18_400_000,
                debtBalance: 9_100_000,
                occupancy: 91,
                noi: 1_210_000,
                riskScore: 34,
                nextAction: "Review renewal risk and medical tenant expansion options."
            ),
            PortfolioHolding(
                name: "Logistics North",
                market: "Melbourne",
                assetClass: AssetClass.industrial.rawValue,
                marketValue: 31_800_000,
                debtBalance: 15_900_000,
                occupancy: 97,
                noi: 2_020_000,
                riskScore: 22,
                nextAction: "Prepare valuation update and debt refinance sensitivity."
            ),
            PortfolioHolding(
                name: "Civic Build-to-Rent",
                market: "Sydney",
                assetClass: AssetClass.multifamily.rawValue,
                marketValue: 42_500_000,
                debtBalance: 24_600_000,
                occupancy: 88,
                noi: 2_450_000,
                riskScore: 47,
                nextAction: "Prioritize leasing campaign and rent-gap analysis."
            )
        ].forEach(context.insert)

        [
            DealOpportunity(
                name: "Westgate Industrial Park",
                market: "Perth",
                assetClass: AssetClass.industrial.rawValue,
                stage: DealStage.underwriting.rawValue,
                askingPrice: 22_000_000,
                projectedIRR: 15.6,
                equityMultiple: 1.92,
                capRate: 6.1,
                leverage: 58,
                sponsorQuality: 8,
                dataConfidence: 8,
                thesis: "Underrented warehouse portfolio with near-term lease resets and limited competing supply."
            ),
            DealOpportunity(
                name: "Town Centre Retail Strip",
                market: "Gold Coast",
                assetClass: AssetClass.retail.rawValue,
                stage: DealStage.screening.rawValue,
                askingPrice: 12_750_000,
                projectedIRR: 11.2,
                equityMultiple: 1.48,
                capRate: 5.4,
                leverage: 63,
                sponsorQuality: 6,
                dataConfidence: 5,
                thesis: "High foot traffic but tenant sales data requires validation."
            ),
            DealOpportunity(
                name: "Riverbend Mixed Use",
                market: "Adelaide",
                assetClass: AssetClass.mixedUse.rawValue,
                stage: DealStage.committee.rawValue,
                askingPrice: 19_300_000,
                projectedIRR: 13.9,
                equityMultiple: 1.76,
                capRate: 5.8,
                leverage: 61,
                sponsorQuality: 7,
                dataConfidence: 7,
                thesis: "Mixed-use repositioning with residential demand support and manageable capex."
            )
        ].forEach(context.insert)

        context.insert(SyncCheckpoint(
            state: SyncState.cloudReady.rawValue,
            lastBackupAt: .now.addingTimeInterval(-3_600),
            deviceScope: "Private user database",
            note: "Secure backup workflow is scaffolded. Configure a production sync provider, conflict policy, and role governance before release."
        ))
    }
}

extension Double {
    var currencyText: String {
        formatted(.currency(code: "AUD").precision(.fractionLength(0)))
    }
}
