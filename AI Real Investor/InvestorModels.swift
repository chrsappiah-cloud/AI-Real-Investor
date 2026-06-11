import Foundation
import SwiftData

enum InvestorRole: String, CaseIterable, Identifiable {
    case principal = "Principal"
    case acquisitions = "Acquisitions"
    case assetManagement = "Asset Management"
    case investorRelations = "Investor Relations"

    var id: String { rawValue }
}

enum AssetClass: String, CaseIterable, Identifiable {
    case multifamily = "Multifamily"
    case industrial = "Industrial"
    case office = "Office"
    case retail = "Retail"
    case mixedUse = "Mixed Use"
    case land = "Land"

    var id: String { rawValue }
}

enum DealStage: String, CaseIterable, Identifiable {
    case sourced = "Sourced"
    case screening = "Screening"
    case underwriting = "Underwriting"
    case committee = "Investment Committee"
    case closed = "Closed"
    case rejected = "Rejected"

    var id: String { rawValue }
}

enum StrategyMode: String, CaseIterable, Identifiable {
    case investmentCommittee = "IC Memo"
    case dealScreen = "Deal Screen"
    case portfolioStrategy = "Portfolio Strategy"
    case assetManagement = "Asset Management"
    case documentExtraction = "Document Extraction"

    var id: String { rawValue }
}

enum SyncState: String, CaseIterable, Identifiable {
    case localOnly = "Local Only"
    case cloudReady = "CloudKit Ready"
    case synced = "Synced"
    case attention = "Needs Attention"

    var id: String { rawValue }
}

@Model
final class InvestorProfile {
    var name: String
    var firmName: String
    var role: String
    var investmentThesis: String
    var targetIRR: Double
    var targetEquityMultiple: Double
    var maxDealSize: Double
    var createdAt: Date

    init(
        name: String,
        firmName: String,
        role: String = InvestorRole.principal.rawValue,
        investmentThesis: String,
        targetIRR: Double,
        targetEquityMultiple: Double,
        maxDealSize: Double,
        createdAt: Date = .now
    ) {
        self.name = name
        self.firmName = firmName
        self.role = role
        self.investmentThesis = investmentThesis
        self.targetIRR = targetIRR
        self.targetEquityMultiple = targetEquityMultiple
        self.maxDealSize = maxDealSize
        self.createdAt = createdAt
    }
}

@Model
final class PortfolioHolding {
    var name: String
    var market: String
    var assetClass: String
    var marketValue: Double
    var debtBalance: Double
    var occupancy: Double
    var noi: Double
    var riskScore: Int
    var nextAction: String
    var updatedAt: Date

    init(
        name: String,
        market: String,
        assetClass: String,
        marketValue: Double,
        debtBalance: Double,
        occupancy: Double,
        noi: Double,
        riskScore: Int,
        nextAction: String,
        updatedAt: Date = .now
    ) {
        self.name = name
        self.market = market
        self.assetClass = assetClass
        self.marketValue = marketValue
        self.debtBalance = debtBalance
        self.occupancy = occupancy
        self.noi = noi
        self.riskScore = riskScore
        self.nextAction = nextAction
        self.updatedAt = updatedAt
    }
}

@Model
final class DealOpportunity {
    var name: String
    var market: String
    var assetClass: String
    var stage: String
    var askingPrice: Double
    var projectedIRR: Double
    var equityMultiple: Double
    var capRate: Double
    var leverage: Double
    var sponsorQuality: Int
    var dataConfidence: Int
    var thesis: String
    var createdAt: Date

    init(
        name: String,
        market: String,
        assetClass: String,
        stage: String,
        askingPrice: Double,
        projectedIRR: Double,
        equityMultiple: Double,
        capRate: Double,
        leverage: Double,
        sponsorQuality: Int,
        dataConfidence: Int,
        thesis: String,
        createdAt: Date = .now
    ) {
        self.name = name
        self.market = market
        self.assetClass = assetClass
        self.stage = stage
        self.askingPrice = askingPrice
        self.projectedIRR = projectedIRR
        self.equityMultiple = equityMultiple
        self.capRate = capRate
        self.leverage = leverage
        self.sponsorQuality = sponsorQuality
        self.dataConfidence = dataConfidence
        self.thesis = thesis
        self.createdAt = createdAt
    }
}

@Model
final class StrategyDraft {
    var title: String
    var mode: String
    var prompt: String
    var generatedSummary: String
    var requiresReview: Bool
    var createdAt: Date

    init(
        title: String,
        mode: String,
        prompt: String,
        generatedSummary: String,
        requiresReview: Bool = true,
        createdAt: Date = .now
    ) {
        self.title = title
        self.mode = mode
        self.prompt = prompt
        self.generatedSummary = generatedSummary
        self.requiresReview = requiresReview
        self.createdAt = createdAt
    }
}

@Model
final class SyncCheckpoint {
    var state: String
    var lastBackupAt: Date
    var deviceScope: String
    var note: String

    init(
        state: String,
        lastBackupAt: Date,
        deviceScope: String,
        note: String
    ) {
        self.state = state
        self.lastBackupAt = lastBackupAt
        self.deviceScope = deviceScope
        self.note = note
    }
}
