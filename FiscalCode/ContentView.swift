//
//  ContentView.swift
//  FiscalCode
//
//  Created by Marta Pancaldi on 1/8/26.
//

import SwiftUI

struct ContentView: View {
    @State private var firstName = ""
    @State private var lastName = ""
    @State private var gender: Gender = .female
    @State private var birthDate = Calendar.current.date(byAdding: .year, value: -30, to: .now) ?? .now
    @State private var municipality: Municipality?
    @State private var showingMunicipalityPicker = false
    @State private var justCopied = false
    @FocusState private var focusedField: Field?

    private enum Field { case firstName, lastName }

    private let calculator = FiscalCodeCalculator()

    /// The fiscal code, or nil until every field is filled in.
    private var fiscalCode: String? {
        guard let municipality,
              !firstName.trimmingCharacters(in: .whitespaces).isEmpty,
              !lastName.trimmingCharacters(in: .whitespaces).isEmpty else { return nil }
        return calculator.calculate(
            firstName: firstName,
            lastName: lastName,
            birthDate: birthDate,
            gender: gender,
            municipalityCode: municipality.cadastralCode
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Personal data") {
                    TextField("First name", text: $firstName)
                        .textContentType(.givenName)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                        .submitLabel(.next)
                        .focused($focusedField, equals: .firstName)
                        .onSubmit { focusedField = .lastName }
                    TextField("Last name", text: $lastName)
                        .textContentType(.familyName)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                        .submitLabel(.done)
                        .focused($focusedField, equals: .lastName)
                    Picker("Sex", selection: $gender) {
                        Text("Female").tag(Gender.female)
                        Text("Male").tag(Gender.male)
                    }
                    .pickerStyle(.segmented)
                }

                Section("Birth") {
                    DatePicker("Date of birth", selection: $birthDate, in: ...Date.now, displayedComponents: .date)
                    Button {
                        focusedField = nil
                        showingMunicipalityPicker = true
                    } label: {
                        HStack {
                            Text("Place of birth")
                                .foregroundStyle(.primary)
                            Spacer()
                            Text(municipality?.displayName ?? String(localized: "Choose…"))
                                .foregroundStyle(.secondary)
                            Image(systemName: "chevron.right")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                    }
                }

                Section("Fiscal code") {
                    if let fiscalCode {
                        Text(fiscalCode)
                            .font(.system(.title2, design: .monospaced, weight: .semibold))
                            .minimumScaleFactor(0.6)
                            .lineLimit(1)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .accessibilityLabel(fiscalCode.map(String.init).joined(separator: " "))
                        Button {
                            UIPasteboard.general.string = fiscalCode
                            justCopied = true
                            Task {
                                try? await Task.sleep(for: .seconds(1.5))
                                justCopied = false
                            }
                        } label: {
                            Label(justCopied ? "Copied" : "Copy", systemImage: justCopied ? "checkmark" : "doc.on.doc")
                        }
                        .sensoryFeedback(.success, trigger: justCopied) { _, copied in copied }
                        ShareLink(item: fiscalCode) {
                            Label("Share", systemImage: "square.and.arrow.up")
                        }
                    } else {
                        Text("Fill in all the fields to see your fiscal code.")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Fiscal Code")
            .scrollDismissesKeyboard(.interactively)
            .sheet(isPresented: $showingMunicipalityPicker) {
                MunicipalityPicker(selection: $municipality)
            }
        }
    }
}

/// Searchable list of Italian municipalities.
struct MunicipalityPicker: View {
    @Binding var selection: Municipality?
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    var body: some View {
        NavigationStack {
            List(Municipality.search(query)) { municipality in
                Button {
                    selection = municipality
                    dismiss()
                } label: {
                    HStack {
                        Text(municipality.displayName)
                            .foregroundStyle(.primary)
                        Spacer()
                        Text(municipality.cadastralCode)
                            .font(.footnote.monospaced())
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .overlay {
                if query.isEmpty {
                    ContentUnavailableView("Search a municipality or foreign country", systemImage: "magnifyingglass")
                } else if Municipality.search(query).isEmpty {
                    ContentUnavailableView.search(text: query)
                }
            }
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Municipality or foreign country")
            .navigationTitle("Place of birth")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}

#Preview {
    ContentView()
}
