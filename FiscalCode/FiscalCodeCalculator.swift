//
//  FiscalCodeCalculator.swift
//  FiscalCode
//
//  Created by Marta Pancaldi on 1/8/26.
//

import Foundation

enum Gender {
    case male
    case female
}

struct FiscalCodeCalculator {

    // MARK: - Public API

    /// Computes the 16-character Italian fiscal code.
    func calculate(
        firstName: String,
        lastName: String,
        birthDate: Date,
        gender: Gender,
        municipalityCode: String   // 4-char Belfiore/catastale code, e.g. "H501" for Rome
    ) -> String {
        let surname  = encodeSurname(lastName)
        let name     = encodeName(firstName)
        let year     = encodeBirthYear(birthDate)
        let month    = encodeBirthMonth(birthDate)
        let day      = encodeBirthDayAndGender(birthDate, gender: gender)
        let partial  = surname + name + year + String(month) + day + municipalityCode
        let check    = encodeCheckCharacter(partial)
        return partial + String(check)
    }

    // MARK: - Name / Surname Encoding

    /// Encodes the surname into exactly 3 uppercase characters.
    /// Rule: take consonants in order, then vowels in order, pad with 'X' if still short.
    private func encodeSurname(_ surname: String) -> String {
        let (consonants, vowels) = extractConsonantsAndVowels(from: surname)
        return pad(consonants + vowels)
    }

    /// Encodes the first name into exactly 3 uppercase characters.
    /// Rule: if the name has 4 or more consonants, pick the 1st, 3rd, and 4th.
    ///       Otherwise take consonants in order, then vowels in order, pad with 'X'.
    private func encodeName(_ name: String) -> String {
        let (consonants, vowels) = extractConsonantsAndVowels(from: name)
        if consonants.count >= 4 {
            return String([consonants[0], consonants[2], consonants[3]])
        }
        return pad(consonants + vowels)
    }

    /// Takes the first 3 characters, padding with 'X' if shorter.
    private func pad(_ characters: [Character]) -> String {
        String((characters + [Character("X"), "X", "X"]).prefix(3))
    }

    /// Splits a string into its consonants and vowels (in order), uppercased.
    /// Ignores spaces, accents, and any non-alphabetic characters.
    private func extractConsonantsAndVowels(from string: String) -> (consonants: [Character], vowels: [Character]) {
        let letters = transliterated(string)
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "it_IT"))
            .uppercased()
            .filter { $0 >= "A" && $0 <= "Z" }
        let vowelSet: Set<Character> = ["A", "E", "I", "O", "U"]
        return (letters.filter { !vowelSet.contains($0) }, letters.filter { vowelSet.contains($0) })
    }

    /// Letters that diacritic folding leaves untouched, mapped to their plain Latin equivalent.
    private static let transliterations: [Character: String] = [
        "Ł": "L", "ł": "l", "Đ": "D", "đ": "d", "Ħ": "H", "ħ": "h", "ı": "i",
        "Æ": "AE", "æ": "ae", "Œ": "OE", "œ": "oe",
    ]

    private func transliterated(_ string: String) -> String {
        string.map { Self.transliterations[$0] ?? String($0) }.joined()
    }

    // MARK: - Date Encoding

    private var calendar: Calendar { Calendar(identifier: .gregorian) }

    /// Returns the last 2 digits of the birth year, zero-padded (e.g. 1990 → "90", 2005 → "05").
    private func encodeBirthYear(_ date: Date) -> String {
        let year = calendar.component(.year, from: date)
        return String(format: "%02d", year % 100)
    }

    /// Returns the single-letter month code.
    /// Jan=A  Feb=B  Mar=C  Apr=D  May=E  Jun=H
    /// Jul=L  Aug=M  Sep=P  Oct=R  Nov=S  Dec=T
    private func encodeBirthMonth(_ date: Date) -> Character {
        let codes = Array("ABCDEHLMPRST")
        return codes[calendar.component(.month, from: date) - 1]
    }

    /// Returns the 2-digit birth-day string, zero-padded.
    /// Males:   day of month as-is      (e.g. the 7th → "07")
    /// Females: day of month + 40       (e.g. the 7th → "47")
    private func encodeBirthDayAndGender(_ date: Date, gender: Gender) -> String {
        let day = calendar.component(.day, from: date)
        return String(format: "%02d", gender == .female ? day + 40 : day)
    }

    // MARK: - Check Character

    /// Values for characters in odd positions (1-based: 1, 3, 5, …), indexed by A–Z / 0–9 (digits map like A–J).
    private static let oddValues = [1, 0, 5, 7, 9, 13, 15, 17, 19, 21, 2, 4, 18, 20, 11, 3, 6, 8, 12, 14, 16, 10, 22, 25, 24, 23]

    /// Computes the single check character from the first 15 characters of the code.
    ///
    /// Algorithm:
    ///   - Characters at odd positions  (1-based: 1, 3, 5, …) → special lookup table (values differ from standard)
    ///   - Characters at even positions (1-based: 2, 4, 6, …) → standard value (A=0 … Z=25, 0=0 … 9=9)
    ///   - Sum all 15 values, take mod 26, convert result to letter A–Z
    private func encodeCheckCharacter(_ partialCode: String) -> Character {
        let letters = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ")
        var sum = 0
        for (index, char) in partialCode.enumerated() {
            // Digits share the table index of A–J.
            let value: Int
            if let digit = char.wholeNumberValue, char.isASCII {
                value = digit
            } else {
                value = Int(char.asciiValue ?? 65) - 65
            }
            sum += index % 2 == 0 ? Self.oddValues[value] : value
        }
        return letters[sum % 26]
    }
}
