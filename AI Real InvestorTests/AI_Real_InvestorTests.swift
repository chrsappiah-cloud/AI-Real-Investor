import Testing
@testable import AI_Real_Investor

struct AIRealInvestorTests {
    @Test func dealScoreAdvancesStrongDeal() {
        let profile = InvestorProfile(
            name: "Investor",
            firmName: "Mandate Capital",
            investmentThesis: "Core-plus real estate with disciplined leverage.",
            targetIRR: 13,
            targetEquityMultiple: 1.7,
            maxDealSize: 30_000_000
        )
        let deal = DealOpportunity(
            name: "Prime Industrial",
            market: "Brisbane",
            assetClass: AssetClass.industrial.rawValue,
            stage: DealStage.underwriting.rawValue,
            askingPrice: 20_000_000,
            projectedIRR: 16,
            equityMultiple: 1.9,
            capRate: 6.2,
            leverage: 58,
            sponsorQuality: 8,
            dataConfidence: 8,
            thesis: "Under-rented logistics asset."
        )

        let result = DealScoringEngine.score(deal: deal, profile: profile)

        #expect(result.score >= 80)
        #expect(result.label == "Prime")
        #expect(result.risks.isEmpty)
    }

    @Test func dealScoreFlagsWeakDataAndExcessSize() {
        let profile = InvestorProfile(
            name: "Investor",
            firmName: "Mandate Capital",
            investmentThesis: "Core-plus real estate with disciplined leverage.",
            targetIRR: 14,
            targetEquityMultiple: 1.8,
            maxDealSize: 10_000_000
        )
        let deal = DealOpportunity(
            name: "Speculative Retail",
            market: "Gold Coast",
            assetClass: AssetClass.retail.rawValue,
            stage: DealStage.screening.rawValue,
            askingPrice: 18_000_000,
            projectedIRR: 10,
            equityMultiple: 1.4,
            capRate: 5.0,
            leverage: 75,
            sponsorQuality: 5,
            dataConfidence: 4,
            thesis: "Tenant sales need validation."
        )

        let result = DealScoringEngine.score(deal: deal, profile: profile)

        #expect(result.score < 60)
        #expect(result.risks.contains("Deal size exceeds mandate."))
        #expect(result.risks.contains("Underwriting data confidence is weak."))
    }

    @Test func promptFactoryIncludesGovernanceLanguage() {
        let prompt = StrategyPromptFactory.prompt(
            mode: .investmentCommittee,
            profile: nil,
            holdings: [],
            deals: []
        )

        #expect(prompt.contains("investment committee"))
        #expect(prompt.contains("human approval checkpoints"))
    }
}
