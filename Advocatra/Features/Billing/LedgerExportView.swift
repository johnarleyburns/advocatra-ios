// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import AdvocatraViews
import SwiftUI
import UniformTypeIdentifiers

/// A file of payments for Saldima, GnuCash or a spreadsheet.
struct LedgerExportView: View {
    let model: AppModel
    @State private var first: Date
    @State private var last = Date()
    @State private var cashOnly = true
    @State private var exporting = false
    @State private var result: String?

    init(model: AppModel) {
        self.model = model
        let year = Calendar.current.component(.year, from: Date())
        _first = State(initialValue: CaseDay.date(from: "\(year)-01-01", calendar: .current) ?? Date())
    }

    private var csv: String {
        model.records.paymentsCsv(
            from: CaseDay.string(from: first, calendar: .current), to: CaseDay.string(from: last, calendar: .current),
            methods: cashOnly ? [.cash] : Set(PaymentMethod.allCases))
    }

    var body: some View {
        let count = csv.split(separator: "\n").count - 1
        Form {
            Section {
                Toggle("Cash only", isOn: $cashOnly)
            } footer: {
                Text(
                    cashOnly
                        ? "Zelle, checks and transfers reach Saldima through your bank, so this leaves them out. That "
                            + "way nothing counts twice. In Saldima, import the file into your cash account."
                        : "Use this only for an account that Saldima does not refresh from your bank. Otherwise "
                            + "income counts twice.")
            }
            Section {
                DatePicker("From", selection: $first, displayedComponents: .date)
                DatePicker("To", selection: $last, displayedComponents: .date)
            } footer: {
                Text("Start the day after your last export. The file names the client and the invoice, not the work.")
            }
            Section {
                Button("Save \(count) \(count == 1 ? "Payment" : "Payments") as CSV") { exporting = true }
                    .disabled(count == 0)
                if let result { Text(result).foregroundStyle(Color.quiet) }
            } footer: {
                Text("The file is not encrypted.")
            }
        }
        .navigationTitle("Export for Saldima")
        .navigationBarTitleDisplayMode(.inline)
        .fileExporter(
            isPresented: $exporting, document: SavedFile(data: Data(csv.utf8)), contentType: .commaSeparatedText,
            defaultFilename: "Advocatra payments \(model.today).csv"
        ) { outcome in
            if case .success = outcome { result = "Saved." } else { result = "The file was not saved." }
        }
    }
}
