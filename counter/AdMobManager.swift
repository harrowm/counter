// AdMobManager.swift
// Wraps Google Mobile Ads: BannerAdView (UIViewRepresentable) for the counter screen footer,
// and RewardedAdManager (@Observable) which preloads and presents rewarded video ads.
// (c) Malcolm Harrow 2026

import SwiftUI
import GoogleMobileAds

// MARK: - BannerAdView

struct BannerAdView: UIViewControllerRepresentable {
    private let adUnitID = "ca-app-pub-3940256099942544/2934735716"

    func makeUIViewController(context: Context) -> BannerViewController {
        BannerViewController(adUnitID: adUnitID)
    }

    func updateUIViewController(_ uiViewController: BannerViewController, context: Context) {}
}

final class BannerViewController: UIViewController {
    private let adUnitID: String
    private var bannerView: BannerView?

    init(adUnitID: String) {
        self.adUnitID = adUnitID
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        loadBanner()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        bannerView?.frame = CGRect(
            x: 0,
            y: 0,
            width: view.bounds.width,
            height: bannerView?.frame.height ?? AdSizeBanner.size.height
        )
    }

    private func loadBanner() {
        let banner = BannerView(adSize: AdSizeBanner)
        banner.adUnitID = adUnitID
        banner.rootViewController = self
        banner.delegate = self
        banner.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(banner)

        NSLayoutConstraint.activate([
            banner.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            banner.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        banner.load(Request())
        bannerView = banner
    }
}

extension BannerViewController: BannerViewDelegate {
    func bannerView(_ bannerView: BannerView, didFailToReceiveAdWithError error: Error) {
        print("[AdMob] Banner failed: \(error.localizedDescription)")
    }
}

// MARK: - RewardedAdManager

@Observable @MainActor
final class RewardedAdManager: NSObject {
    private let adUnitID = "ca-app-pub-3940256099942544/1712485313"

    private(set) var isAdReady = false
    private(set) var isLoading = false
    var errorMessage: String?

    private var rewardedAd: RewardedAd?

    override init() {
        super.init()
        Task { await preload() }
    }

    func preload() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil

        do {
            rewardedAd = try await RewardedAd.load(
                with: adUnitID,
                request: Request()
            )
            rewardedAd?.fullScreenContentDelegate = self
            isAdReady = true
        } catch {
            errorMessage = error.localizedDescription
            isAdReady = false
            print("[AdMob] Rewarded preload failed: \(error.localizedDescription)")
        }

        isLoading = false
    }

    func showAd(from rootViewController: UIViewController, reward: @escaping (Int) -> Void) {
        guard let ad = rewardedAd, isAdReady else {
            print("[AdMob] Rewarded ad not ready")
            Task { await preload() }
            return
        }

        isAdReady = false

        ad.present(from: rootViewController) { [weak self] in
            let amount = Int(truncating: ad.adReward.amount)
            reward(amount > 0 ? amount : 10)
            _ = self
        }
    }
}

extension RewardedAdManager: FullScreenContentDelegate {
    nonisolated func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        Task { @MainActor in
            await self.preload()
        }
    }

    nonisolated func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) {
        Task { @MainActor in
            self.errorMessage = error.localizedDescription
            self.isAdReady = false
            print("[AdMob] Rewarded failed to present: \(error.localizedDescription)")
            await self.preload()
        }
    }

    nonisolated func adWillPresentFullScreenContent(_ ad: FullScreenPresentingAd) {
        print("[AdMob] Rewarded ad will present")
    }
}

// MARK: - RootViewControllerKey

struct RootViewControllerKey: EnvironmentKey {
    static let defaultValue: UIViewController? = nil
}

extension EnvironmentValues {
    var rootViewController: UIViewController? {
        get { self[RootViewControllerKey.self] }
        set { self[RootViewControllerKey.self] = newValue }
    }
}
