// StoreService.swift
// StoreKit 2 기반 인앱결제 서비스 — 프리미엄 구독 관리

import Foundation
import StoreKit
import os

/// StoreKit 2 기반 인앱결제 서비스
@MainActor
final class StoreService: ObservableObject {
    static let shared = StoreService()

    private nonisolated static let logger = Logger(
        subsystem: Constants.App.bundleId,
        category: "StoreService"
    )

    /// 프리미엄 구독 상품
    @Published private(set) var premiumProduct: StoreKit.Product?
    /// 현재 프리미엄 구독 활성 여부
    @Published private(set) var isPremiumActive: Bool = false
    /// 구매 진행 중 여부
    @Published private(set) var isPurchasing: Bool = false

    private var transactionListener: Task<Void, Never>?

    private init() {
        transactionListener = listenForTransactions()
        Task {
            await loadProducts()
            await updatePurchasedStatus()
        }
    }

    deinit {
        transactionListener?.cancel()
    }

    // MARK: - 상품 로드

    func loadProducts() async {
        do {
            let products = try await StoreKit.Product.products(
                for: [Constants.Subscription.premiumProductId]
            )
            premiumProduct = products.first
        } catch {
            Self.logger.error("상품 로드 실패: \(error.localizedDescription)")
        }
    }

    // MARK: - 구매

    func purchasePremium() async -> Bool {
        guard let product = premiumProduct else {
            Self.logger.warning("구매 실패: 상품 정보 없음")
            return false
        }

        isPurchasing = true
        defer { isPurchasing = false }

        do {
            let result = try await product.purchase()

            switch result {
            case .success(let verification):
                let transaction = try checkVerified(verification)
                await transaction.finish()
                await updatePurchasedStatus()
                Self.logger.info("프리미엄 구매 완료")
                return true

            case .userCancelled:
                Self.logger.info("사용자가 구매를 취소함")
                return false

            case .pending:
                Self.logger.info("구매 승인 대기 중")
                return false

            @unknown default:
                Self.logger.warning("알 수 없는 구매 결과")
                return false
            }
        } catch {
            Self.logger.error("구매 처리 실패: \(error.localizedDescription)")
            return false
        }
    }

    // MARK: - 구매 복원

    func restorePurchases() async {
        do {
            try await AppStore.sync()
            await updatePurchasedStatus()
            Self.logger.info("구매 복원 완료")
        } catch {
            Self.logger.error("구매 복원 실패: \(error.localizedDescription)")
        }
    }

    // MARK: - 구독 상태 확인

    func updatePurchasedStatus() async {
        var hasActiveSubscription = false

        for await result in Transaction.currentEntitlements {
            do {
                let transaction = try checkVerified(result)
                if transaction.productID == Constants.Subscription.premiumProductId,
                   transaction.revocationDate == nil {
                    hasActiveSubscription = true
                    break
                }
            } catch {
                Self.logger.error("구독 상태 확인 중 거래 검증 실패: \(error.localizedDescription)")
                continue
            }
        }

        isPremiumActive = hasActiveSubscription
    }

    // MARK: - Private

    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified(_, let error):
            throw error
        case .verified(let safe):
            return safe
        }
    }

    private func listenForTransactions() -> Task<Void, Never> {
        Task.detached { [weak self] in
            for await result in Transaction.updates {
                guard let self = self else { break }
                do {
                    let transaction = try await self.checkVerified(result)
                    await transaction.finish()
                    await self.updatePurchasedStatus()
                } catch {
                    Self.logger.error("거래 검증 실패 (finish 미호출): \(error.localizedDescription)")
                }
            }
        }
    }
}
