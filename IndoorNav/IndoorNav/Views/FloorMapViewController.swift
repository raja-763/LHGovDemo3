import UIKit

final class FloorMapViewController: UIViewController {

    // MARK: - Dependencies

    private var floorPlan: FloorPlan!
    private var posEngine: PositioningEngine!
    private var navService: NavigationService!

    func configure(floorPlan: FloorPlan, positioningEngine: PositioningEngine, navigationService: NavigationService) {
        self.floorPlan = floorPlan
        self.posEngine = positioningEngine
        self.navService = navigationService
    }

    // MARK: - UI

    private let scrollView = UIScrollView()
    private let mapContainer = UIView()
    private let mapImageView = UIImageView()
    private let userDot = UIView()
    private let pathLayer = CAShapeLayer()
    private let destinationPicker = UIPickerView()
    private let destinationLabel = UILabel()
    private let startNavButton = UIButton(type: .system)

    private var destinations: [NavigationNode] = []
    private var selectedDestination: NavigationNode?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        title = "Floor Map"
        setupUI()
        destinations = floorPlan.nodes.filter { $0.isDestination }
    }

    // MARK: - Setup

    private func setupUI() {
        // Scroll + zoom
        scrollView.minimumZoomScale = 0.5
        scrollView.maximumZoomScale = 4.0
        scrollView.delegate = self
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)

        mapContainer.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(mapContainer)

        // Floor plan image (falls back to generated placeholder)
        mapImageView.contentMode = .scaleAspectFit
        mapImageView.image = UIImage(named: floorPlan.imageName) ?? generatePlaceholderMap()
        mapImageView.translatesAutoresizingMaskIntoConstraints = false
        mapContainer.addSubview(mapImageView)

        // Path overlay
        pathLayer.strokeColor = UIColor.systemBlue.cgColor
        pathLayer.fillColor = UIColor.clear.cgColor
        pathLayer.lineWidth = 3
        pathLayer.lineDashPattern = [8, 4]
        mapImageView.layer.addSublayer(pathLayer)

        // Node labels
        for node in floorPlan.nodes {
            addNodeMarker(node)
        }

        // User dot
        userDot.backgroundColor = .systemRed
        userDot.layer.cornerRadius = 8
        userDot.frame = CGRect(x: 0, y: 0, width: 16, height: 16)
        userDot.isHidden = true
        mapContainer.addSubview(userDot)

        // Destination picker panel
        let panel = buildPickerPanel()
        panel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(panel)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),

            panel.topAnchor.constraint(equalTo: scrollView.bottomAnchor),
            panel.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            panel.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            panel.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
            panel.heightAnchor.constraint(equalToConstant: 160),

            mapContainer.widthAnchor.constraint(equalTo: scrollView.widthAnchor),
            mapContainer.heightAnchor.constraint(equalTo: scrollView.heightAnchor),

            mapImageView.topAnchor.constraint(equalTo: mapContainer.topAnchor, constant: 8),
            mapImageView.leadingAnchor.constraint(equalTo: mapContainer.leadingAnchor, constant: 8),
            mapImageView.trailingAnchor.constraint(equalTo: mapContainer.trailingAnchor, constant: -8),
            mapImageView.bottomAnchor.constraint(equalTo: mapContainer.bottomAnchor, constant: -8)
        ])
    }

    private func buildPickerPanel() -> UIView {
        let panel = UIView()
        panel.backgroundColor = .secondarySystemBackground

        destinationLabel.text = "Select Destination"
        destinationLabel.font = .systemFont(ofSize: 13, weight: .semibold)
        destinationLabel.textColor = .secondaryLabel
        destinationLabel.translatesAutoresizingMaskIntoConstraints = false

        destinationPicker.dataSource = self
        destinationPicker.delegate = self
        destinationPicker.translatesAutoresizingMaskIntoConstraints = false

        startNavButton.setTitle("Start Navigation", for: .normal)
        startNavButton.titleLabel?.font = .systemFont(ofSize: 16, weight: .bold)
        startNavButton.backgroundColor = .systemBlue
        startNavButton.setTitleColor(.white, for: .normal)
        startNavButton.layer.cornerRadius = 10
        startNavButton.translatesAutoresizingMaskIntoConstraints = false
        startNavButton.addTarget(self, action: #selector(startNavTapped), for: .touchUpInside)

        panel.addSubview(destinationLabel)
        panel.addSubview(destinationPicker)
        panel.addSubview(startNavButton)

        NSLayoutConstraint.activate([
            destinationLabel.topAnchor.constraint(equalTo: panel.topAnchor, constant: 8),
            destinationLabel.centerXAnchor.constraint(equalTo: panel.centerXAnchor),

            destinationPicker.topAnchor.constraint(equalTo: destinationLabel.bottomAnchor),
            destinationPicker.leadingAnchor.constraint(equalTo: panel.leadingAnchor),
            destinationPicker.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -120),
            destinationPicker.heightAnchor.constraint(equalToConstant: 100),

            startNavButton.centerYAnchor.constraint(equalTo: destinationPicker.centerYAnchor),
            startNavButton.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -16),
            startNavButton.widthAnchor.constraint(equalToConstant: 96),
            startNavButton.heightAnchor.constraint(equalToConstant: 44)
        ])
        return panel
    }

    private func addNodeMarker(_ node: NavigationNode) {
        let pos = floorPlan.normalised(position: node.position)
        let dot = UIView()
        dot.backgroundColor = node.isDestination ? .systemGreen : .systemOrange
        dot.layer.cornerRadius = 5
        dot.translatesAutoresizingMaskIntoConstraints = false
        mapImageView.addSubview(dot)

        let label = UILabel()
        label.text = node.label
        label.font = .systemFont(ofSize: 9, weight: .medium)
        label.textColor = .label
        label.translatesAutoresizingMaskIntoConstraints = false
        mapImageView.addSubview(label)

        NSLayoutConstraint.activate([
            dot.widthAnchor.constraint(equalToConstant: 10),
            dot.heightAnchor.constraint(equalToConstant: 10),
            dot.centerXAnchor.constraint(equalTo: mapImageView.leadingAnchor,
                                         constant: mapImageView.bounds.width * pos.x),
            dot.centerYAnchor.constraint(equalTo: mapImageView.topAnchor,
                                         constant: mapImageView.bounds.height * pos.y),
            label.topAnchor.constraint(equalTo: dot.bottomAnchor, constant: 2),
            label.centerXAnchor.constraint(equalTo: dot.centerXAnchor)
        ])
    }

    // MARK: - Public update

    func update(position: PositioningEngine.Position) {
        userDot.isHidden = false
        let size = mapImageView.bounds
        let x = size.width  * position.point.x
        let y = size.height * position.point.y
        UIView.animate(withDuration: 0.3) {
            self.userDot.center = CGPoint(x: x, y: y)
        }
        drawPath()
    }

    // MARK: - Path drawing

    private func drawPath() {
        let path = UIBezierPath()
        let nodes = navService.currentPath
        guard nodes.count > 1 else { pathLayer.path = nil; return }

        let size = mapImageView.bounds
        for (i, node) in nodes.enumerated() {
            let pos = floorPlan.normalised(position: node.position)
            let pt = CGPoint(x: size.width * pos.x, y: size.height * pos.y)
            if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        pathLayer.path = path.cgPath
    }

    // MARK: - Actions

    @objc private func startNavTapped() {
        guard let dest = selectedDestination else { return }
        // Use nearest beacon node as start; fallback to first node
        let startNode = floorPlan.nodes.first ?? dest
        navService.navigate(to: dest, from: startNode.id)
        drawPath()
    }

    // MARK: - Placeholder map

    private func generatePlaceholderMap() -> UIImage {
        let size = CGSize(width: 600, height: 600)
        UIGraphicsBeginImageContextWithOptions(size, false, 0)
        defer { UIGraphicsEndImageContext() }
        let ctx = UIGraphicsGetCurrentContext()!

        UIColor.systemGray6.setFill()
        ctx.fill(CGRect(origin: .zero, size: size))

        UIColor.systemGray3.setStroke()
        ctx.setLineWidth(2)

        // Outer walls
        let outer = CGRect(x: 20, y: 20, width: 560, height: 560)
        ctx.stroke(outer)

        // Room dividers
        ctx.move(to: CGPoint(x: 300, y: 20)); ctx.addLine(to: CGPoint(x: 300, y: 300))
        ctx.move(to: CGPoint(x: 20, y: 300)); ctx.addLine(to: CGPoint(x: 580, y: 300))
        ctx.strokePath()

        // Labels
        let attrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 20, weight: .medium),
            .foregroundColor: UIColor.systemGray
        ]
        ("Entrance" as NSString).draw(at: CGPoint(x: 100, y: 520), withAttributes: attrs)
        ("Office A" as NSString).draw(at: CGPoint(x: 350, y: 100), withAttributes: attrs)
        ("Office B" as NSString).draw(at: CGPoint(x: 350, y: 400), withAttributes: attrs)
        ("Lobby"    as NSString).draw(at: CGPoint(x: 100, y: 100), withAttributes: attrs)

        return UIGraphicsGetImageFromCurrentImageContext()!
    }
}

// MARK: - UIScrollViewDelegate

extension FloorMapViewController: UIScrollViewDelegate {
    func viewForZooming(in scrollView: UIScrollView) -> UIView? { mapContainer }
}

// MARK: - UIPickerView

extension FloorMapViewController: UIPickerViewDataSource, UIPickerViewDelegate {
    func numberOfComponents(in pickerView: UIPickerView) -> Int { 1 }
    func pickerView(_ pickerView: UIPickerView, numberOfRowsInComponent component: Int) -> Int { destinations.count }
    func pickerView(_ pickerView: UIPickerView, titleForRow row: Int, forComponent component: Int) -> String? {
        destinations[row].label
    }
    func pickerView(_ pickerView: UIPickerView, didSelectRow row: Int, inComponent component: Int) {
        selectedDestination = destinations[row]
    }
}
