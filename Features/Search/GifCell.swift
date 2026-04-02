import UIKit
import SDWebImage

/// Displays a single animated GIF inside the search results grid
final class GifCell: UICollectionViewCell {
    static let reuseIdentifier: String = "GifCell"

    private let gifImageView = SDAnimatedImageView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
    }
    
    /// Resets the cell before it is reused by the collection view
    override func prepareForReuse() {
        super.prepareForReuse()
        gifImageView.sd_cancelCurrentImageLoad()
        gifImageView.stopAnimating()
        gifImageView.image = nil
    }

    private func setupUI() {
        contentView.clipsToBounds = true
        contentView.layer.cornerRadius = 12
        contentView.backgroundColor = .secondarySystemBackground
        
        gifImageView.backgroundColor = .tertiarySystemBackground
        gifImageView.translatesAutoresizingMaskIntoConstraints = false
        gifImageView.contentMode = .scaleAspectFill
        gifImageView.clipsToBounds = true
        gifImageView.autoPlayAnimatedImage = true
        gifImageView.shouldCustomLoopCount = false
        gifImageView.sd_imageIndicator = SDWebImageActivityIndicator.medium

        contentView.addSubview(gifImageView)

        NSLayoutConstraint.activate([
            gifImageView.topAnchor.constraint(equalTo: contentView.topAnchor),
            gifImageView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            gifImageView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            gifImageView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor)
        ])
    }
    
    /// Loads and displays the GIF from the provided URL string.
    func configure(with urlString: String) {
        guard let url = URL(string: urlString) else {
            gifImageView.image = nil
            return
        }

        gifImageView.sd_setImage(
            with: url,
            placeholderImage: nil,
            options: [.retryFailed, .scaleDownLargeImages, .continueInBackground]
        )
    }
}
