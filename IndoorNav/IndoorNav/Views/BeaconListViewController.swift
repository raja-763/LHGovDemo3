import UIKit

final class BeaconListViewController: UIViewController {

    private var beaconScanner: BeaconScanner!
    private var floorPlan: FloorPlan!
    private var liveReadings: [BeaconReading] = []

    private let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private let emptyLabel = UILabel()

    func configure(beaconScanner: BeaconScanner, floorPlan: FloorPlan) {
        self.beaconScanner = beaconScanner
        self.floorPlan = floorPlan
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Beacons"
        view.backgroundColor = .systemGroupedBackground
        setupTable()
        beaconScanner.delegate = self
    }

    private func setupTable() {
        tableView.frame = view.bounds
        tableView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        tableView.register(BeaconCell.self, forCellReuseIdentifier: BeaconCell.id)
        tableView.dataSource = self
        view.addSubview(tableView)

        emptyLabel.text = "No beacons detected.\nMake sure Bluetooth and Location are enabled."
        emptyLabel.numberOfLines = 0
        emptyLabel.textAlignment = .center
        emptyLabel.textColor = .secondaryLabel
        emptyLabel.font = .systemFont(ofSize: 15)
        tableView.backgroundView = emptyLabel
    }
}

// MARK: - BeaconScannerDelegate

extension BeaconListViewController: BeaconScannerDelegate {
    func beaconScanner(_ scanner: BeaconScanner, didRange readings: [BeaconReading]) {
        liveReadings = readings.sorted { $0.accuracy < $1.accuracy }
        emptyLabel.isHidden = !liveReadings.isEmpty
        tableView.reloadData()
    }

    func beaconScanner(_ scanner: BeaconScanner, didFailWith error: Error) {}
    func beaconScannerDidUpdateAuthorization(_ scanner: BeaconScanner, authorized: Bool) {}
}

// MARK: - UITableViewDataSource

extension BeaconListViewController: UITableViewDataSource {

    func numberOfSections(in tableView: UITableView) -> Int { 2 }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        section == 0 ? liveReadings.count : floorPlan.beacons.count
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        section == 0 ? "Live Readings" : "Configured Beacons"
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: BeaconCell.id, for: indexPath) as! BeaconCell
        if indexPath.section == 0 {
            cell.configure(with: liveReadings[indexPath.row])
        } else {
            cell.configure(with: floorPlan.beacons[indexPath.row])
        }
        return cell
    }
}

// MARK: - BeaconCell

private final class BeaconCell: UITableViewCell {
    static let id = "BeaconCell"

    private let nameLabel   = UILabel()
    private let detailLabel = UILabel()
    private let rssiLabel   = UILabel()
    private let signalView  = UIProgressView(progressViewStyle: .bar)

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        nameLabel.font = .systemFont(ofSize: 14, weight: .semibold)
        detailLabel.font = .systemFont(ofSize: 11)
        detailLabel.textColor = .secondaryLabel
        rssiLabel.font = .monospacedDigitSystemFont(ofSize: 13, weight: .regular)
        rssiLabel.textColor = .systemBlue
        rssiLabel.textAlignment = .right

        let stack = UIStackView(arrangedSubviews: [nameLabel, detailLabel, signalView])
        stack.axis = .vertical
        stack.spacing = 3
        stack.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(stack)
        rssiLabel.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(rssiLabel)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 10),
            stack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: rssiLabel.leadingAnchor, constant: -8),
            stack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -10),

            rssiLabel.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            rssiLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            rssiLabel.widthAnchor.constraint(equalToConstant: 70)
        ])
    }

    required init?(coder: NSCoder) { fatalError() }

    func configure(with reading: BeaconReading) {
        nameLabel.text = reading.beacon.name
        detailLabel.text = "UUID: \(reading.beacon.uuid.uuidString.prefix(8))... · M:\(reading.beacon.major) m:\(reading.beacon.minor)"
        rssiLabel.text = "\(reading.rssi) dBm\n\(String(format: "%.1f", reading.accuracy))m"
        rssiLabel.numberOfLines = 2

        let normalized = Float(max(0, min(1, (Double(reading.rssi) + 100) / 60)))
        signalView.progress = normalized
        signalView.progressTintColor = rssiColor(rssi: reading.rssi)
    }

    func configure(with beacon: Beacon) {
        nameLabel.text = beacon.name
        detailLabel.text = "UUID: \(beacon.uuid.uuidString.prefix(8))... · M:\(beacon.major) m:\(beacon.minor)"
        rssiLabel.text = beacon.cloudAnchorId != nil ? "Anchored" : "No anchor"
        rssiLabel.numberOfLines = 1
        rssiLabel.textColor = beacon.cloudAnchorId != nil ? .systemGreen : .secondaryLabel
        signalView.progress = 0
    }

    private func rssiColor(rssi: Int) -> UIColor {
        if rssi > -60 { return .systemGreen }
        if rssi > -80 { return .systemYellow }
        return .systemRed
    }
}
