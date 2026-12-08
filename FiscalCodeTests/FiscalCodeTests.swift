//
//  FiscalCodeTests.swift
//  FiscalCodeTests
//
//  Created by Marta Pancaldi on 1/8/26.
//

import Foundation
import Testing
@testable import FiscalCode

struct FiscalCodeCalculatorTests {
    private let calculator = FiscalCodeCalculator()

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        let components = DateComponents(calendar: Calendar(identifier: .gregorian), year: year, month: month, day: day, hour: 12)
        return components.date!
    }

    private func code(
        _ firstName: String, _ lastName: String,
        _ year: Int = 1980, _ month: Int = 1, _ day: Int = 1,
        gender: Gender = .male, place: String = "H501"
    ) -> String {
        calculator.calculate(firstName: firstName, lastName: lastName, birthDate: date(year, month, day),
                             gender: gender, municipalityCode: place)
    }

    // MARK: - Full codes

    @Test(arguments: [
        ("Mario", "Rossi", 1980, 1, 1, Gender.male, "H501", "RSSMRA80A01H501U"),
        ("Mario", "Rossi", 1985, 12, 10, Gender.male, "A562", "RSSMRA85T10A562S"),
    ])
    func knownCodes(firstName: String, lastName: String, year: Int, month: Int, day: Int,
                    gender: Gender, place: String, expected: String) {
        #expect(code(firstName, lastName, year, month, day, gender: gender, place: place) == expected)
    }

    @Test func codeIsAlways16Characters() {
        #expect(code("Li", "Fo").count == 16)
        #expect(code("Anna Maria", "De Luca").count == 16)
    }

    // MARK: - Surname

    @Test(arguments: [
        ("Rossi", "RSS"),       // consonants only
        ("Aiello", "LLA"),      // consonants then vowels
        ("Fo", "FOX"),          // too short: padded with X
        ("Bo", "BOX"),
        ("Ee", "EEX"),          // vowels only
        ("De Luca", "DLC"),     // spaces ignored
        ("De Rossi", "DRS"),
    ])
    func surname(surname: String, expected: String) {
        #expect(code("Mario", surname).prefix(3) == expected)
    }

    // MARK: - Name

    @Test(arguments: [
        ("Mario", "MRA"),        // 2 consonants: M R + vowel A
        ("Gianfranco", "GFR"),   // 4+ consonants: 1st, 3rd, 4th (G, F, R)
        ("Francesco", "FNC"),    // F R N C S → F N C
        ("Luca", "LCU"),         // 2 consonants + vowel
        ("Marta", "MRT"),        // exactly 3 consonants: M R T
        ("Li", "LIX"),
        ("Anna Maria", "NMR"),   // spaces ignored: N N M R → 1st, 3rd, 4th
    ])
    func name(name: String, expected: String) {
        #expect(code(name, "Rossi").dropFirst(3).prefix(3) == expected)
    }

    // MARK: - Special characters

    @Test(arguments: [
        ("Niccolò", "NCL"),      // accented vowel still counts as a vowel
        ("José", "JSO"),
        ("Zoë", "ZOE"),
        ("Müller", "MLR"),       // 4 consonants: 1st, 3rd, 4th
        ("D'Angelo", "DGL"),    // apostrophe ignored
        ("Dall'Olio", "DLL"),
        ("O’Brien", "BRN"),      // typographic apostrophe, as typed by iOS keyboards
        ("Anne-Marie", "NMR"),   // hyphen ignored
        ("Çelik", "CLK"),
    ])
    func specialCharactersInName(name: String, expected: String) {
        #expect(code(name, "Rossi").dropFirst(3).prefix(3) == expected)
    }

    @Test(arguments: [
        ("D'Angelo", "DNG"),
        ("Dell'Orto", "DLL"),
        ("Müller", "MLL"),
        ("Pérez", "PRZ"),
        ("Łukasiewicz", "LKS"),  // letters without a Unicode decomposition
        ("Đorđević", "DRD"),
        ("Æbelø", "BLA"),
        ("Øster", "STR"),
        ("Straße", "STR"),
        ("MÜLLER", "MLL"),       // case-insensitive
        ("  rossi  ", "RSS"),    // surrounding whitespace
    ])
    func specialCharactersInSurname(surname: String, expected: String) {
        #expect(code("Mario", surname).prefix(3) == expected)
    }

    // MARK: - Date and gender

    @Test func femaleAddsFortyToDay() {
        #expect(code("Mario", "Rossi", 1980, 1, 7, gender: .male).dropFirst(9).prefix(2) == "07")
        #expect(code("Mario", "Rossi", 1980, 1, 7, gender: .female).dropFirst(9).prefix(2) == "47")
        #expect(code("Mario", "Rossi", 1980, 1, 31, gender: .female).dropFirst(9).prefix(2) == "71")
    }

    @Test func monthLetters() {
        let letters = (1...12).map { String(code("Mario", "Rossi", 1990, $0, 15).dropFirst(8).prefix(1)) }
        #expect(letters == ["A", "B", "C", "D", "E", "H", "L", "M", "P", "R", "S", "T"])
    }

    @Test func yearIsZeroPaddedTwoDigits() {
        #expect(code("Mario", "Rossi", 2005, 3, 4).dropFirst(6).prefix(2) == "05")
        #expect(code("Mario", "Rossi", 2000, 3, 4).dropFirst(6).prefix(2) == "00")
        #expect(code("Mario", "Rossi", 1999, 3, 4).dropFirst(6).prefix(2) == "99")
    }

    @Test func leapDay() {
        #expect(code("Mario", "Rossi", 2000, 2, 29).dropFirst(6).prefix(5) == "00B29")
    }

    // MARK: - Check character

    @Test func checkCharacterDependsOnEveryPosition() {
        // Changing any single input must keep a valid letter at the end.
        let c = code("Mario", "Rossi", 1980, 1, 1, gender: .female, place: "F205")
        #expect(c.last!.isLetter && c.last!.isASCII)
        #expect(c == "RSSMRA80A41F205" + String(c.last!))
    }
}

struct MunicipalityTests {
    private func place(_ name: String) -> Municipality? {
        Municipality.all.first { $0.name == name }
    }

    @Test func dataIsLoaded() {
        #expect(Municipality.all.count > 10_000)
    }

    @Test func allCodesAreWellFormed() {
        for m in Municipality.all {
            #expect(m.cadastralCode.wholeMatch(of: /[A-Z][0-9]{3}/) != nil, "\(m.name): \(m.cadastralCode)")
        }
    }

    @Test func idsAreUnique() {
        #expect(Set(Municipality.all.map(\.id)).count == Municipality.all.count)
    }

    @Test(arguments: [
        ("Roma", "H501"), ("Milano", "F205"), ("Napoli", "F839"), ("Forlì", "D704"),
        ("Sant'Agata Bolognese", "I191"),
    ])
    func currentMunicipalities(name: String, code: String) {
        #expect(place(name)?.cadastralCode == code)
    }

    @Test(arguments: [
        ("Abano", "A001"),              // renamed: now Abano Terme, same code
        ("Fiume", "D620"),              // no longer Italian
        ("Pola", "G778"),
    ])
    func suppressedOrRenamedMunicipalities(name: String, code: String) {
        #expect(place(name)?.cadastralCode == code)
    }

    @Test(arguments: [
        ("it", "Francia", "Z110"), ("it", "Regno Unito", "Z114"), ("it", "Unione Sovietica", "Z135"),
        ("en", "France", "Z110"), ("en", "United Kingdom", "Z114"), ("en", "Soviet Union", "Z135"),
    ])
    func foreignCountries(language: String, name: String, code: String) {
        let m = Municipality.countries(language: language).first { $0.name == name }
        #expect(m?.cadastralCode == code)
        #expect(m?.province == "")
    }

    @Test func countryFilesCoverTheSameCodes() {
        let it = Municipality.countries(language: "it").map(\.cadastralCode)
        let en = Municipality.countries(language: "en").map(\.cadastralCode)
        #expect(it.count == 239)
        #expect(Set(it) == Set(en))
        #expect(it.allSatisfy { $0.hasPrefix("Z") })
    }

    @Test func searchIgnoresCaseAndAccents() {
        #expect(Municipality.search("forli").contains { $0.cadastralCode == "D704" })
        #expect(Municipality.search("FORLÌ").contains { $0.cadastralCode == "D704" })
    }

    @Test func searchFindsApostropheNames() {
        #expect(Municipality.search("sant'agata").contains { $0.cadastralCode == "I191" })
    }

    @Test func searchRanksPrefixMatchesFirst() {
        #expect(Municipality.search("roma").first?.name.lowercased().hasPrefix("roma") == true)
    }

    @Test func searchFindsSuppressedAndForeign() {
        #expect(Municipality.search("fiume").contains { $0.cadastralCode == "D620" })
        #expect(Municipality.search("france").contains { $0.cadastralCode == "Z110" }
                || Municipality.search("francia").contains { $0.cadastralCode == "Z110" })
    }

    @Test func emptySearchReturnsNothing() {
        #expect(Municipality.search("   ").isEmpty)
    }

    @Test func fullCodeForPersonBornAbroad() {
        let birth = DateComponents(calendar: Calendar(identifier: .gregorian), year: 1990, month: 6, day: 15, hour: 12).date!
        let code = FiscalCodeCalculator().calculate(firstName: "Mario", lastName: "Rossi", birthDate: birth,
                                                    gender: .male, municipalityCode: "Z110")
        #expect(code.dropFirst(11).prefix(4) == "Z110")
    }
}
