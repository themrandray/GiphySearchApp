import UIKit

/// Main screen for searching GIFs, showing results, and handling pagination
final class SearchViewController: UIViewController {
    private let searchBar = UISearchBar()
    private let statusLabel = UILabel()
    private let apiClient = GiphyAPIClient()
    private let collectionView: UICollectionView
    private let activityIndicator = UIActivityIndicatorView(style: .large)
    private let retryButton = UIButton(type: .system)
    private let networkMonitor = NetworkMonitor.shared
    weak var coordinator: AppCoordinator?

    private var searchTask: Task<Void, Never>?
    private var gifs: [GifObject] = []
    private var currentQuery = ""
    private var currentOffset = 0
    private var isLoading = false
    private var canLoadMore = true
    private var lastLoadMoreTriggerOffset: CGFloat = 0

    init() {
        let layout = UICollectionViewFlowLayout()
        let spacing: CGFloat = 12
        layout.minimumInteritemSpacing = spacing
        layout.minimumLineSpacing = spacing
        layout.sectionInset = UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)

        collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        let layout = UICollectionViewFlowLayout()
        let spacing: CGFloat = 12
        layout.minimumInteritemSpacing = spacing
        layout.minimumLineSpacing = spacing
        layout.sectionInset = UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)

        collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        super.init(coder: coder)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        searchBar.delegate = self
        collectionView.dataSource = self
        collectionView.delegate = self
        
        networkMonitor.startMonitoring { [weak self] isConnected in
            guard let self else { return }

            Task { @MainActor in
                if !isConnected {
                    self.searchTask?.cancel()
                    self.activityIndicator.stopAnimating()
                    self.isLoading = false
                    self.retryButton.isHidden = self.currentQuery.isEmpty
                    self.collectionView.isHidden = true
                    self.statusLabel.isHidden = false
                    self.statusLabel.text = "No internet connection."
                } else {
                    self.retryButton.isHidden = self.currentQuery.isEmpty

                    if self.gifs.isEmpty {
                        self.collectionView.isHidden = true
                        self.statusLabel.isHidden = false

                        if self.currentQuery.isEmpty {
                            self.statusLabel.text = "Type to search GIFs"
                        } else {
                            self.statusLabel.text = "Connection restored. Tap Retry."
                        }
                    }
                }
            }
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        collectionView.collectionViewLayout.invalidateLayout()
    }
    
    /// Builds the search screen UI and sets up layout constraints
    private func setupUI() {
        view.backgroundColor = .systemBackground
        title = "Giphy Search"

        searchBar.placeholder = "Search GIFs"
        searchBar.translatesAutoresizingMaskIntoConstraints = false
        
        retryButton.setTitle("Retry", for: .normal)
        retryButton.titleLabel?.font = .systemFont(ofSize: 17, weight: .semibold)
        retryButton.translatesAutoresizingMaskIntoConstraints = false
        retryButton.isHidden = true
        retryButton.addTarget(self, action: #selector(retryButtonTapped), for: .touchUpInside)

        statusLabel.text = "Type to search GIFs"
        statusLabel.textAlignment = .center
        statusLabel.numberOfLines = 0
        statusLabel.translatesAutoresizingMaskIntoConstraints = false

        collectionView.translatesAutoresizingMaskIntoConstraints = false
        collectionView.backgroundColor = .clear
        collectionView.register(GifCell.self, forCellWithReuseIdentifier: GifCell.reuseIdentifier)
        collectionView.isHidden = true

        activityIndicator.translatesAutoresizingMaskIntoConstraints = false
        activityIndicator.hidesWhenStopped = true

        view.addSubview(searchBar)
        view.addSubview(statusLabel)
        view.addSubview(retryButton)
        view.addSubview(collectionView)
        view.addSubview(activityIndicator)

        NSLayoutConstraint.activate([
            searchBar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            searchBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            searchBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),

            statusLabel.topAnchor.constraint(equalTo: searchBar.bottomAnchor, constant: 40),
            statusLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            statusLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            
            retryButton.topAnchor.constraint(equalTo: statusLabel.bottomAnchor, constant: 16),
            retryButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),

            collectionView.topAnchor.constraint(equalTo: searchBar.bottomAnchor, constant: 8),
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            activityIndicator.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            activityIndicator.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])
    }
    
    /// Converts app errors into readable messages for the user
    private func userFriendlyMessage(for error: Error) -> String {
        if let networkError = error as? NetworkError {
            return networkError.localizedDescription
        } else {
            return "Something went wrong. Please try again."
        }
    }
    
    /// Retries the last search query after a network or server error
    @objc
    private func retryButtonTapped() {
        guard !currentQuery.isEmpty else { return }
        performSearch(query: currentQuery)
    }
    
    /// Starts a new GIF search with debounce and resets previous pagination state
    private func performSearch(query: String) {
        searchTask?.cancel()

        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard trimmedQuery.count >= 2 || trimmedQuery.isEmpty else {
            gifs = []
            searchTask?.cancel()
            isLoading = false
            activityIndicator.stopAnimating()
            collectionView.reloadData()
            collectionView.isHidden = true
            statusLabel.isHidden = false
            statusLabel.text = "Enter at least 2 characters"
            return
        }
        
        currentQuery = trimmedQuery
        currentOffset = 0
        lastLoadMoreTriggerOffset = 0
        canLoadMore = true

        guard !trimmedQuery.isEmpty else {
            gifs = []
            isLoading = false
            activityIndicator.stopAnimating()
            retryButton.isHidden = true
            collectionView.reloadData()
            collectionView.isHidden = true
            statusLabel.isHidden = false
            statusLabel.text = "Type to search GIFs"
            return
        }

        collectionView.isHidden = true
        statusLabel.isHidden = false
        retryButton.isHidden = true
        statusLabel.text = "Searching..."
        isLoading = true
        activityIndicator.startAnimating()

        searchTask = Task { [weak self] in
            guard let self else { return }

            // Small delay is used to avoid sending a request on every keystroke while the user is typing.
            try? await Task.sleep(nanoseconds: UInt64(Constants.defaultSearchDelay * 1_000_000_000))

            if Task.isCancelled { return }

            do {
                let response = try await apiClient.fetchGIFs(
                    query: trimmedQuery,
                    limit: Constants.pageLimit,
                    offset: 0
                )

                if Task.isCancelled { return }

                await MainActor.run {
                    self.gifs = response.data
                    self.currentOffset = response.pagination.offset + response.pagination.count
                    self.canLoadMore = !response.data.isEmpty && self.gifs.count < response.pagination.totalCount
                    self.isLoading = false
                    self.activityIndicator.stopAnimating()
                    self.collectionView.reloadData()

                    let hasResults = !response.data.isEmpty
                    self.collectionView.isHidden = !hasResults
                    self.statusLabel.isHidden = hasResults
                    self.statusLabel.text = hasResults ? nil : "No GIFs found."
                }
            } catch {
                if Task.isCancelled { return }

                await MainActor.run {
                    self.gifs = []
                    self.isLoading = false
                    self.activityIndicator.stopAnimating()
                    self.collectionView.reloadData()
                    self.collectionView.isHidden = true
                    self.statusLabel.isHidden = false
                    self.statusLabel.text = self.userFriendlyMessage(for: error)
                    self.retryButton.isHidden = false
                }
            }
        }
    }
    
    // Pagination is triggered when the user scrolls near the bottom of the current results list.
    private func loadMoreGIFs() {
        guard !isLoading, canLoadMore, !currentQuery.isEmpty else { return }

        isLoading = true

        Task { [weak self] in
            guard let self else { return }

            do {
                let response = try await apiClient.fetchGIFs(
                    query: currentQuery,
                    limit: Constants.pageLimit,
                    offset: currentOffset
                )

                await MainActor.run {
                    self.gifs.append(contentsOf: response.data)
                    self.currentOffset = response.pagination.offset + response.pagination.count
                    self.canLoadMore = !response.data.isEmpty && self.gifs.count < response.pagination.totalCount
                    self.isLoading = false
                    self.collectionView.reloadData()
                }
            } catch {
                await MainActor.run {
                    self.isLoading = false
                }
            }
        }
    }
}

extension SearchViewController: UISearchBarDelegate {
    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        performSearch(query: searchText)
    }
}

extension SearchViewController: UICollectionViewDataSource, UICollectionViewDelegate, UICollectionViewDelegateFlowLayout {
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        gifs.count
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        let gif = gifs[indexPath.item]
        coordinator?.showGifDetails(
            gifURL: gif.images.original.url,
            title: gif.title
        )
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let gif = gifs[indexPath.item]

        guard let cell = collectionView.dequeueReusableCell(
            withReuseIdentifier: GifCell.reuseIdentifier,
            for: indexPath
        ) as? GifCell else {
            return UICollectionViewCell()
        }

        cell.configure(with: gif.images.fixedWidth.url)
        return cell
    }

    func collectionView(
        _ collectionView: UICollectionView,
        layout collectionViewLayout: UICollectionViewLayout,
        sizeForItemAt indexPath: IndexPath
    ) -> CGSize {
        let spacing: CGFloat = 12
        let horizontalInsets: CGFloat = 24
        let columns: CGFloat = 2

        let totalSpacing = spacing * (columns - 1)
        let availableWidth = collectionView.bounds.width - horizontalInsets - totalSpacing
        let itemWidth = floor(availableWidth / columns)

        return CGSize(width: itemWidth, height: itemWidth)
    }

    // When the user gets close to the bottom, the next page of GIFs is requested automatically.
    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        let offsetY = scrollView.contentOffset.y
        let contentHeight = scrollView.contentSize.height
        let visibleHeight = scrollView.frame.size.height

        let threshold = contentHeight - visibleHeight - 300

        if offsetY > threshold, abs(offsetY - lastLoadMoreTriggerOffset) > 200 {
            lastLoadMoreTriggerOffset = offsetY
            loadMoreGIFs()
        }
    }
}
