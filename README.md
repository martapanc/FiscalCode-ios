# FiscalCode

An iOS app that calculates the Italian *codice fiscale* from a person's name, surname, sex, date and place of birth.
Everything runs on-device, with no network access or accounts. The UI is available in English and Italian.

## How it works

The 16-character code is built as described on [Wikipedia](https://it.wikipedia.org/wiki/Codice_fiscale):

| Part | Characters | Rule |
| --- | --- | --- |
| Surname | 3 | Consonants, then vowels, padded with `X` |
| Name | 3 | With 4+ consonants: 1st, 3rd and 4th. Otherwise as for the surname |
| Birth year | 2 | Last two digits |
| Birth month | 1 | `A B C D E H L M P R S T` for January to December |
| Birth day | 2 | Day of the month, +40 for women |
| Place | 4 | Cadastral (Belfiore) code of the municipality or foreign country |
| Check | 1 | Weighted sum of the previous 15 characters, modulo 26 |

Accents, apostrophes, hyphens and spaces are ignored. Letters with no Unicode decomposition (`Ł`, `Đ`, `Æ`, …)
are transliterated first.

Not supported: omocodia (the letter substitutions used when two people would get the same code).

## Project layout

| Path | Contents |
| --- | --- |
| `FiscalCode/FiscalCodeCalculator.swift` | The calculation, with no UI dependencies |
| `FiscalCode/Municipality.swift` | Loads and searches the place data |
| `FiscalCode/ContentView.swift` | The form and the searchable place picker |
| `FiscalCode/Data/comuni.csv` | Italian municipalities, `name;province;code` |
| `FiscalCode/Data/countries_it.csv`, `countries_en.csv` | Countries and former states, `name;code` |
| `FiscalCode/Localizable.xcstrings` | English and Italian strings |
| `FiscalCodeTests/` | Unit tests (Swift Testing) |

### Place data

- **Municipalities** come from [Comuni-ITA](https://github.com/Samurai016/Comuni-ITA). They include suppressed and
  renamed municipalities (e.g. Fiume, Pola), because people were born there. Entries are deduplicated by name and code.
- **Foreign countries** come from the ISTAT *Storico Paesi esteri* list, which includes former states such as the
  Soviet Union and Czechoslovakia. The list is split into two files so that users can search in their own language
  ("United Kingdom" or "Regno Unito"). Italian is used when the app language is Italian, English otherwise. The
  language is read once at launch.

To refresh the data, regenerate the CSVs in the same formats and run the tests. They check that every code is
well formed, that list IDs are unique, and that both country files cover the same codes.

## Building and testing

Open `FiscalCode.xcodeproj` in Xcode and run the `FiscalCode` scheme. The deployment target is iOS 26.5.
Run the tests with Cmd+U. They cover known reference codes, special characters in names, dates and gender,
suppressed places and countries in both languages.
