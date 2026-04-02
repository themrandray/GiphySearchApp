import UIKit
import SDWebImage

/// Displays the selected GIF in a larger view together with its title
final class GifDetailViewController: UIViewController {
    private let gifURL: String
    private let gifTitleText: String

    private let gifImageView = SDAnimatedImageView()
    private let titleLabel = UILabel()

    init(gifURL: String, title: String) {
        self.gifURL = gifURL
        self.gifTitleText = title
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    /// Stops GIF playback and cancels loading when the screen is dismissed
    deinit {
        gifImageView.sd_cancelCurrentImageLoad()
        gifImageView.stopAnimating()
        gifImageView.image = nil
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
    }

    private func setupUI() {
        view.backgroundColor = .systemBackground
        title = "GIF"

        gifImageView.translatesAutoresizingMaskIntoConstraints = false
        gifImageView.contentMode = .scaleAspectFit
        gifImageView.clipsToBounds = true
        gifImageView.autoPlayAnimatedImage = true
        gifImageView.shouldCustomLoopCount = false
        gifImageView.backgroundColor = .tertiarySystemBackground
        gifImageView.sd_imageIndicator = SDWebImageActivityIndicator.large

        titleLabel.text = gifTitleText.isEmpty ? "Untitled GIF" : gifTitleText
        titleLabel.font = .systemFont(ofSize: 18, weight: .semibold)
        titleLabel.textAlignment = .center
        titleLabel.numberOfLines = 0
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(gifImageView)
        view.addSubview(titleLabel)

        NSLayoutConstraint.activate([
            gifImageView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            gifImageView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            gifImageView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            gifImageView.heightAnchor.constraint(equalTo: gifImageView.widthAnchor),

            titleLabel.topAnchor.constraint(equalTo: gifImageView.bottomAnchor, constant: 16),
            titleLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            titleLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16)
        ])

        if let url = URL(string: gifURL) {
            // The animated GIF is loaded asynchronously and displayed with SDWebImage
            gifImageView.sd_setImage(
                with: url,
                placeholderImage: nil,
                options: [.retryFailed, .scaleDownLargeImages, .continueInBackground]
            )
        }
    }
}
