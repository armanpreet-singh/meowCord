//! Deterministic SPDX expression and identifier validation.
//!
//! This crate intentionally has no third-party dependencies. The checked-in
//! SPDX 3.29.0 catalogue is a compact projection of the repository's canonical
//! JSON catalogue. See the crate README for its source identity and refresh
//! procedure.

use std::collections::{HashMap, HashSet};
use std::sync::OnceLock;

const MAX_PARENTHESIS_DEPTH: usize = 128;
const EXPECTED_LICENSE_COUNT: usize = 740;
const EXPECTED_EXCEPTION_COUNT: usize = 86;
const MAX_CATALOGUE_BYTES: usize = 64 * 1024;

/// Supported parser outcomes, serialized using the legacy PowerShell labels.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub enum ValidationStatus {
    Valid,
    ValidWithCustomReference,
    DeprecatedIdentifier,
    UnknownIdentifier,
    InvalidSyntax,
    NonStandardSeparator,
    NoLicenseDeclaration,
}

impl ValidationStatus {
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Valid => "VALID",
            Self::ValidWithCustomReference => "VALID_WITH_CUSTOM_REFERENCE",
            Self::DeprecatedIdentifier => "DEPRECATED_IDENTIFIER",
            Self::UnknownIdentifier => "UNKNOWN_IDENTIFIER",
            Self::InvalidSyntax => "INVALID_SYNTAX",
            Self::NonStandardSeparator => "NON_STANDARD_SEPARATOR",
            Self::NoLicenseDeclaration => "NO_LICENSE_DECLARATION",
        }
    }
}

/// The six expression-level fields emitted by the existing PowerShell parser.
#[derive(Clone, Debug, Eq, PartialEq)]
pub struct SpdxValidationRecord {
    pub validation_status: ValidationStatus,
    pub used_license_ids: String,
    pub used_exception_ids: String,
    pub custom_license_refs: String,
    pub custom_exception_refs: String,
    pub diagnostics: String,
}

impl SpdxValidationRecord {
    fn empty(status: ValidationStatus, diagnostics: impl Into<String>) -> Self {
        Self {
            validation_status: status,
            used_license_ids: String::new(),
            used_exception_ids: String::new(),
            custom_license_refs: String::new(),
            custom_exception_refs: String::new(),
            diagnostics: diagnostics.into(),
        }
    }
}

/// A pinned identifier catalogue. Lookups are deliberately case-sensitive.
#[derive(Clone, Debug)]
pub struct Catalogue {
    version: String,
    licenses: HashMap<String, bool>,
    exceptions: HashMap<String, bool>,
}

impl Catalogue {
    /// Parse the compact, deterministic TSV projection of SPDX JSON.
    ///
    /// Header: `SPDX-LICENSE-LIST<TAB>version<TAB>license-count<TAB>exception-count`
    /// Rows: `L<TAB>identifier<TAB>true|false` or `E<TAB>identifier<TAB>true|false`.
    /// Inputs larger than 64 KiB are rejected before parsing.
    pub fn from_tsv(contents: &str) -> Result<Self, String> {
        if contents.len() > MAX_CATALOGUE_BYTES {
            return Err(format!(
                "SPDX catalogue exceeds maximum size of {MAX_CATALOGUE_BYTES} bytes."
            ));
        }

        let mut lines = contents.lines();
        let header = lines
            .next()
            .ok_or_else(|| "SPDX catalogue is empty.".to_string())?;
        let header_fields: Vec<&str> = header.split('\t').collect();
        if header_fields.len() != 4 || header_fields[0] != "SPDX-LICENSE-LIST" {
            return Err("SPDX catalogue header is malformed.".to_string());
        }
        let version = header_fields[1];
        if version != "3.29.0" {
            return Err(format!(
                "Unexpected SPDX license list version '{version}'. Expected 3.29.0."
            ));
        }
        let expected_licenses = header_fields[2]
            .parse::<usize>()
            .map_err(|_| "SPDX catalogue license count is invalid.".to_string())?;
        let expected_exceptions = header_fields[3]
            .parse::<usize>()
            .map_err(|_| "SPDX catalogue exception count is invalid.".to_string())?;

        // SPDX 3.29.0 is the only supported projection and has fixed
        // cardinalities. Validate these header values before using them as
        // allocation capacities.
        if expected_licenses != EXPECTED_LICENSE_COUNT
            || expected_exceptions != EXPECTED_EXCEPTION_COUNT
        {
            return Err(format!(
                "Unexpected SPDX catalogue counts for version '{version}': expected {EXPECTED_LICENSE_COUNT} licenses and {EXPECTED_EXCEPTION_COUNT} exceptions, found {expected_licenses} licenses and {expected_exceptions} exceptions."
            ));
        }

        let mut licenses = HashMap::with_capacity(expected_licenses);
        let mut exceptions = HashMap::with_capacity(expected_exceptions);

        for (offset, line) in lines.enumerate() {
            let line_number = offset + 2;
            if line.is_empty() {
                return Err(format!("SPDX catalogue contains an empty row at line {line_number}."));
            }
            let fields: Vec<&str> = line.split('\t').collect();
            if fields.len() != 3 {
                return Err(format!("SPDX catalogue row {line_number} is malformed."));
            }
            let identifier = fields[1];
            if identifier.is_empty()
                || !identifier
                    .bytes()
                    .all(|b| b.is_ascii_alphanumeric() || b == b'.' || b == b'+' || b == b'-')
            {
                return Err(format!("SPDX catalogue identifier at line {line_number} is invalid."));
            }
            let deprecated = match fields[2] {
                "true" => true,
                "false" => false,
                _ => {
                    return Err(format!(
                        "SPDX catalogue deprecated flag at line {line_number} is invalid."
                    ));
                }
            };

            let (target, expected_count, row_kind) = match fields[0] {
                "L" => (&mut licenses, expected_licenses, "license"),
                "E" => (&mut exceptions, expected_exceptions, "exception"),
                _ => {
                    return Err(format!(
                        "SPDX catalogue row type at line {line_number} is invalid."
                    ));
                }
            };

            // Preserve the specific duplicate diagnostic, then enforce the
            // already-validated category ceiling before inserting a new key.
            if target.contains_key(identifier) {
                return Err(format!(
                    "Duplicate SPDX catalogue identifier '{identifier}' at line {line_number}."
                ));
            }
            if target.len() >= expected_count {
                return Err(format!(
                    "SPDX catalogue contains more than {expected_count} {row_kind} rows at line {line_number}."
                ));
            }
            target.insert(identifier.to_string(), deprecated);
        }

        if licenses.len() != expected_licenses || exceptions.len() != expected_exceptions {
            return Err(format!(
                "SPDX catalogue count mismatch: expected {expected_licenses} licenses and {expected_exceptions} exceptions, found {} licenses and {} exceptions.",
                licenses.len(),
                exceptions.len()
            ));
        }

        Ok(Self {
            version: version.to_string(),
            licenses,
            exceptions,
        })
    }

    pub fn version(&self) -> &str {
        &self.version
    }
}

static PINNED_CATALOGUE: OnceLock<Result<Catalogue, String>> = OnceLock::new();

/// Load the repository-pinned SPDX 3.29.0 catalogue exactly once per process.
pub fn pinned_catalogue() -> Result<&'static Catalogue, &'static str> {
    match PINNED_CATALOGUE.get_or_init(|| {
        Catalogue::from_tsv(include_str!("../data/spdx-license-list-3.29.0.tsv"))
    }) {
        Ok(catalogue) => Ok(catalogue),
        Err(error) => Err(error.as_str()),
    }
}

/// Validate one raw Cargo license expression against a pinned catalogue.
pub fn validate_expression(expression: &str, catalogue: &Catalogue) -> SpdxValidationRecord {
    if expression.trim().is_empty() {
        return SpdxValidationRecord::empty(
            ValidationStatus::NoLicenseDeclaration,
            "Cargo metadata does not declare a license expression.",
        );
    }

    // This deliberately precedes tokenization to preserve legacy behavior.
    if expression.contains('/') {
        return SpdxValidationRecord::empty(
            ValidationStatus::NonStandardSeparator,
            "The expression contains '/'. Cargo package metadata commonly uses this legacy separator, but it is not SPDX AND/OR syntax and requires source-text review.",
        );
    }

    let tokens = match tokenize(expression) {
        Ok(tokens) => tokens,
        Err(error) => {
            return SpdxValidationRecord::empty(ValidationStatus::InvalidSyntax, error);
        }
    };

    let mut parser = Parser::new(tokens, catalogue);
    let parse_result = parser
        .read_or_expression()
        .and_then(|()| {
            if parser.token_index != parser.tokens.len() {
                return Err(format!(
                    "Unexpected token '{}' after a complete SPDX expression.",
                    parser.current_token().unwrap_or_default()
                ));
            }
            Ok(())
        });

    if let Err(error) = parse_result {
        return parser.record(ValidationStatus::InvalidSyntax, error);
    }

    let status = if !parser.unknown_identifiers.is_empty() {
        ValidationStatus::UnknownIdentifier
    } else if !parser.deprecated_identifiers.is_empty() {
        ValidationStatus::DeprecatedIdentifier
    } else if !parser.custom_license_refs.is_empty()
        || !parser.custom_exception_refs.is_empty()
    {
        ValidationStatus::ValidWithCustomReference
    } else {
        ValidationStatus::Valid
    };

    let mut diagnostics = Vec::new();
    let unknown = unique_values(&parser.unknown_identifiers);
    if !unknown.is_empty() {
        diagnostics.push(format!("Unknown SPDX identifiers: {}.", unknown.join(", ")));
    }
    let deprecated = unique_values(&parser.deprecated_identifiers);
    if !deprecated.is_empty() {
        diagnostics.push(format!(
            "Deprecated SPDX identifiers: {}.",
            deprecated.join(", ")
        ));
    }
    if !parser.custom_license_refs.is_empty() || !parser.custom_exception_refs.is_empty() {
        diagnostics.push("Custom LicenseRef/AdditionRef identifiers are syntactically permitted but must be matched to the package's actual license text.".to_string());
    }
    if diagnostics.is_empty() {
        diagnostics.push(
            "SPDX expression syntax and identifiers match the pinned SPDX License List."
                .to_string(),
        );
    }

    parser.record(status, diagnostics.join(" "))
}

fn unique_values(values: &[String]) -> Vec<String> {
    let mut seen: HashSet<&str> = HashSet::new();
    values
        .iter()
        .filter(|value| seen.insert(value.as_str()))
        .cloned()
        .collect()
}

fn join_unique(values: &[String], separator: &str) -> String {
    unique_values(values).join(separator)
}

fn is_custom_reference(identifier: &str, prefix: &str) -> bool {
    let Some(suffix) = identifier.strip_prefix(prefix) else {
        return false;
    };
    !suffix.is_empty()
        && suffix
            .bytes()
            .all(|b| b.is_ascii_alphanumeric() || b == b'.' || b == b'-')
}

fn tokenize(expression: &str) -> Result<Vec<String>, String> {
    let chars: Vec<(usize, char)> = expression.char_indices().collect();
    let mut spans: Vec<(usize, usize, String)> = Vec::new();
    let mut index = 0;

    while index < chars.len() {
        let (start, character) = chars[index];
        if character == '(' || character == ')' {
            let end = start + character.len_utf8();
            spans.push((start, end, character.to_string()));
            index += 1;
            continue;
        }
        if character.is_ascii_alphanumeric() {
            let token_start = start;
            index += 1;
            while index < chars.len() {
                let next = chars[index].1;
                if next.is_ascii_alphanumeric() || next == '.' || next == '+' || next == '-' {
                    index += 1;
                } else {
                    break;
                }
            }
            let end = if index < chars.len() {
                chars[index].0
            } else {
                expression.len()
            };
            spans.push((token_start, end, expression[token_start..end].to_string()));
            continue;
        }
        index += 1;
    }

    if spans.is_empty() {
        return Err("No SPDX tokens were found.".to_string());
    }

    let mut cursor = 0;
    let mut tokens = Vec::with_capacity(spans.len());
    for (start, end, token) in spans {
        let gap = &expression[cursor..start];
        if !gap.chars().all(char::is_whitespace) {
            return Err(format!("Unexpected character sequence '{gap}'."));
        }
        tokens.push(token);
        cursor = end;
    }
    let tail = &expression[cursor..];
    if !tail.chars().all(char::is_whitespace) {
        return Err(format!(
            "Unexpected trailing character sequence '{tail}'."
        ));
    }

    Ok(tokens)
}

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
enum PrimaryKind {
    License,
    Group,
}

struct Parser<'a> {
    tokens: Vec<String>,
    token_index: usize,
    parenthesis_depth: usize,
    catalogue: &'a Catalogue,
    used_license_ids: Vec<String>,
    used_exception_ids: Vec<String>,
    custom_license_refs: Vec<String>,
    custom_exception_refs: Vec<String>,
    unknown_identifiers: Vec<String>,
    deprecated_identifiers: Vec<String>,
}

impl<'a> Parser<'a> {
    fn new(tokens: Vec<String>, catalogue: &'a Catalogue) -> Self {
        Self {
            tokens,
            token_index: 0,
            parenthesis_depth: 0,
            catalogue,
            used_license_ids: Vec::new(),
            used_exception_ids: Vec::new(),
            custom_license_refs: Vec::new(),
            custom_exception_refs: Vec::new(),
            unknown_identifiers: Vec::new(),
            deprecated_identifiers: Vec::new(),
        }
    }

    fn current_token(&self) -> Option<&str> {
        self.tokens.get(self.token_index).map(String::as_str)
    }

    fn consume_token(&mut self) -> Result<String, String> {
        let token = self
            .current_token()
            .ok_or_else(|| "Unexpected end of expression.".to_string())?
            .to_string();
        self.token_index += 1;
        Ok(token)
    }

    fn read_primary(&mut self) -> Result<PrimaryKind, String> {
        let Some(token) = self.current_token() else {
            return Err("Expected a license identifier or opening parenthesis.".to_string());
        };

        if token == "(" {
            self.consume_token()?;
            if self.parenthesis_depth >= MAX_PARENTHESIS_DEPTH {
                return Err(format!(
                    "SPDX expression exceeds maximum parenthesis nesting depth of {MAX_PARENTHESIS_DEPTH}."
                ));
            }

            self.parenthesis_depth += 1;
            let nested_result = self.read_or_expression();
            self.parenthesis_depth -= 1;
            nested_result?;

            let closing = self.consume_token()?;
            if closing != ")" {
                return Err(format!("Expected ')' but found '{closing}'."));
            }
            return Ok(PrimaryKind::Group);
        }

        let identifier = self.consume_token()?;
        if identifier == "AND"
            || identifier == "OR"
            || identifier == "WITH"
            || identifier == ")"
        {
            return Err(format!(
                "Expected a license identifier but found '{identifier}'."
            ));
        }

        if is_custom_reference(&identifier, "LicenseRef-") {
            self.custom_license_refs.push(identifier);
            return Ok(PrimaryKind::License);
        }

        match self.catalogue.licenses.get(&identifier) {
            Some(deprecated) => {
                self.used_license_ids.push(identifier.clone());
                if *deprecated {
                    self.deprecated_identifiers.push(identifier);
                }
            }
            None => self.unknown_identifiers.push(identifier),
        }
        Ok(PrimaryKind::License)
    }

    fn read_with_expression(&mut self) -> Result<PrimaryKind, String> {
        let primary_kind = self.read_primary()?;
        if self.current_token() == Some("WITH") {
            if primary_kind != PrimaryKind::License {
                return Err(
                    "WITH may only follow a single license identifier, not a parenthesized expression."
                        .to_string(),
                );
            }
            self.consume_token()?;
            let exception_id = self.consume_token()?;
            if exception_id == "AND"
                || exception_id == "OR"
                || exception_id == "WITH"
                || exception_id == "("
                || exception_id == ")"
            {
                return Err("Expected a license exception identifier after WITH.".to_string());
            }

            if is_custom_reference(&exception_id, "LicenseRef-")
                || is_custom_reference(&exception_id, "AdditionRef-")
            {
                self.custom_exception_refs.push(exception_id);
            } else {
                match self.catalogue.exceptions.get(&exception_id) {
                    Some(deprecated) => {
                        self.used_exception_ids.push(exception_id.clone());
                        if *deprecated {
                            self.deprecated_identifiers.push(exception_id);
                        }
                    }
                    None => self.unknown_identifiers.push(exception_id),
                }
            }
            return Ok(PrimaryKind::License);
        }
        Ok(primary_kind)
    }

    fn read_and_expression(&mut self) -> Result<(), String> {
        self.read_with_expression()?;
        while self.current_token() == Some("AND") {
            self.consume_token()?;
            self.read_with_expression()?;
        }
        Ok(())
    }

    fn read_or_expression(&mut self) -> Result<(), String> {
        self.read_and_expression()?;
        while self.current_token() == Some("OR") {
            self.consume_token()?;
            self.read_and_expression()?;
        }
        Ok(())
    }

    fn record(
        &self,
        validation_status: ValidationStatus,
        diagnostics: impl Into<String>,
    ) -> SpdxValidationRecord {
        SpdxValidationRecord {
            validation_status,
            used_license_ids: join_unique(&self.used_license_ids, " AND/OR "),
            used_exception_ids: join_unique(&self.used_exception_ids, ";"),
            custom_license_refs: join_unique(&self.custom_license_refs, ";"),
            custom_exception_refs: join_unique(&self.custom_exception_refs, ";"),
            diagnostics: diagnostics.into(),
        }
    }
}

#[cfg(test)]
mod tests {
    use super::{
        pinned_catalogue, validate_expression, Catalogue, ValidationStatus,
        EXPECTED_EXCEPTION_COUNT, EXPECTED_LICENSE_COUNT, MAX_CATALOGUE_BYTES,
        MAX_PARENTHESIS_DEPTH,
    };

    struct Golden<'a> {
        id: &'a str,
        expression: &'a str,
        status: ValidationStatus,
        used_license_ids: &'a str,
        used_exception_ids: &'a str,
        custom_license_refs: &'a str,
        custom_exception_refs: &'a str,
        diagnostics: &'a str,
    }

    #[test]
    fn p0_116_golden_cases_preserve_all_six_parser_fields() {
        let catalogue = pinned_catalogue().expect("pinned SPDX catalogue must load");
        let goldens = [
            Golden { id: "G01", expression: "", status: ValidationStatus::NoLicenseDeclaration, used_license_ids: "", used_exception_ids: "", custom_license_refs: "", custom_exception_refs: "", diagnostics: "Cargo metadata does not declare a license expression." },
            Golden { id: "G02", expression: "  \t ", status: ValidationStatus::NoLicenseDeclaration, used_license_ids: "", used_exception_ids: "", custom_license_refs: "", custom_exception_refs: "", diagnostics: "Cargo metadata does not declare a license expression." },
            Golden { id: "G03", expression: "MIT OR Apache-2.0", status: ValidationStatus::Valid, used_license_ids: "MIT AND/OR Apache-2.0", used_exception_ids: "", custom_license_refs: "", custom_exception_refs: "", diagnostics: "SPDX expression syntax and identifiers match the pinned SPDX License List." },
            Golden { id: "G04", expression: "(MIT OR Apache-2.0) AND Unicode-3.0", status: ValidationStatus::Valid, used_license_ids: "MIT AND/OR Apache-2.0 AND/OR Unicode-3.0", used_exception_ids: "", custom_license_refs: "", custom_exception_refs: "", diagnostics: "SPDX expression syntax and identifiers match the pinned SPDX License List." },
            Golden { id: "G05", expression: "Apache-2.0 WITH LLVM-exception", status: ValidationStatus::Valid, used_license_ids: "Apache-2.0", used_exception_ids: "LLVM-exception", custom_license_refs: "", custom_exception_refs: "", diagnostics: "SPDX expression syntax and identifiers match the pinned SPDX License List." },
            Golden { id: "G06", expression: "LicenseRef-Slint-Royalty-free-2.0 OR MIT", status: ValidationStatus::ValidWithCustomReference, used_license_ids: "MIT", used_exception_ids: "", custom_license_refs: "LicenseRef-Slint-Royalty-free-2.0", custom_exception_refs: "", diagnostics: "Custom LicenseRef/AdditionRef identifiers are syntactically permitted but must be matched to the package's actual license text." },
            Golden { id: "G07", expression: "MIT WITH AdditionRef-third-party", status: ValidationStatus::ValidWithCustomReference, used_license_ids: "MIT", used_exception_ids: "", custom_license_refs: "", custom_exception_refs: "AdditionRef-third-party", diagnostics: "Custom LicenseRef/AdditionRef identifiers are syntactically permitted but must be matched to the package's actual license text." },
            Golden { id: "G08", expression: "MIT WITH LicenseRef-exception", status: ValidationStatus::ValidWithCustomReference, used_license_ids: "MIT", used_exception_ids: "", custom_license_refs: "", custom_exception_refs: "LicenseRef-exception", diagnostics: "Custom LicenseRef/AdditionRef identifiers are syntactically permitted but must be matched to the package's actual license text." },
            Golden { id: "G09", expression: "AGPL-1.0", status: ValidationStatus::DeprecatedIdentifier, used_license_ids: "AGPL-1.0", used_exception_ids: "", custom_license_refs: "", custom_exception_refs: "", diagnostics: "Deprecated SPDX identifiers: AGPL-1.0." },
            Golden { id: "G10", expression: "Apache-2.0 WITH Nokia-Qt-exception-1.1", status: ValidationStatus::DeprecatedIdentifier, used_license_ids: "Apache-2.0", used_exception_ids: "Nokia-Qt-exception-1.1", custom_license_refs: "", custom_exception_refs: "", diagnostics: "Deprecated SPDX identifiers: Nokia-Qt-exception-1.1." },
            Golden { id: "G11", expression: "Not-A-Real-SPDX-License", status: ValidationStatus::UnknownIdentifier, used_license_ids: "", used_exception_ids: "", custom_license_refs: "", custom_exception_refs: "", diagnostics: "Unknown SPDX identifiers: Not-A-Real-SPDX-License." },
            Golden { id: "G12", expression: "mit", status: ValidationStatus::UnknownIdentifier, used_license_ids: "", used_exception_ids: "", custom_license_refs: "", custom_exception_refs: "", diagnostics: "Unknown SPDX identifiers: mit." },
            Golden { id: "G13", expression: "Apache-2.0 AND", status: ValidationStatus::InvalidSyntax, used_license_ids: "Apache-2.0", used_exception_ids: "", custom_license_refs: "", custom_exception_refs: "", diagnostics: "Expected a license identifier or opening parenthesis." },
            Golden { id: "G14", expression: "(MIT OR Apache-2.0) WITH LLVM-exception", status: ValidationStatus::InvalidSyntax, used_license_ids: "MIT AND/OR Apache-2.0", used_exception_ids: "", custom_license_refs: "", custom_exception_refs: "", diagnostics: "WITH may only follow a single license identifier, not a parenthesized expression." },
            Golden { id: "G15", expression: "MIT/Apache-2.0", status: ValidationStatus::NonStandardSeparator, used_license_ids: "", used_exception_ids: "", custom_license_refs: "", custom_exception_refs: "", diagnostics: "The expression contains '/'. Cargo package metadata commonly uses this legacy separator, but it is not SPDX AND/OR syntax and requires source-text review." },
            Golden { id: "G16", expression: "MIT OR MIT", status: ValidationStatus::Valid, used_license_ids: "MIT", used_exception_ids: "", custom_license_refs: "", custom_exception_refs: "", diagnostics: "SPDX expression syntax and identifiers match the pinned SPDX License List." },
            Golden { id: "G17", expression: "MIT:Apache-2.0", status: ValidationStatus::InvalidSyntax, used_license_ids: "", used_exception_ids: "", custom_license_refs: "", custom_exception_refs: "", diagnostics: "Unexpected character sequence ':'.", },
            Golden { id: "G18", expression: "MIT OR OR Apache-2.0", status: ValidationStatus::InvalidSyntax, used_license_ids: "MIT", used_exception_ids: "", custom_license_refs: "", custom_exception_refs: "", diagnostics: "Expected a license identifier but found 'OR'." },
            Golden { id: "G19", expression: "AdditionRef-third-party", status: ValidationStatus::UnknownIdentifier, used_license_ids: "", used_exception_ids: "", custom_license_refs: "", custom_exception_refs: "", diagnostics: "Unknown SPDX identifiers: AdditionRef-third-party." },
            Golden { id: "G20", expression: "AGPL-1.0 OR Not-A-Real-SPDX-License", status: ValidationStatus::UnknownIdentifier, used_license_ids: "AGPL-1.0", used_exception_ids: "", custom_license_refs: "", custom_exception_refs: "", diagnostics: "Unknown SPDX identifiers: Not-A-Real-SPDX-License. Deprecated SPDX identifiers: AGPL-1.0." },
        ];

        for golden in goldens {
            let actual = validate_expression(golden.expression, catalogue);
            assert_eq!(actual.validation_status, golden.status, "{} status", golden.id);
            assert_eq!(actual.used_license_ids, golden.used_license_ids, "{} licenses", golden.id);
            assert_eq!(actual.used_exception_ids, golden.used_exception_ids, "{} exceptions", golden.id);
            assert_eq!(actual.custom_license_refs, golden.custom_license_refs, "{} custom licenses", golden.id);
            assert_eq!(actual.custom_exception_refs, golden.custom_exception_refs, "{} custom exceptions", golden.id);
            assert_eq!(actual.diagnostics, golden.diagnostics, "{} diagnostics", golden.id);
        }
    }

    fn nested_license_expression(depth: usize) -> String {
        format!("{}MIT{}", "(".repeat(depth), ")".repeat(depth))
    }

    #[test]
    fn accepts_the_maximum_supported_parenthesis_nesting_depth() {
        let catalogue = pinned_catalogue().expect("pinned SPDX catalogue must load");
        let expression = nested_license_expression(MAX_PARENTHESIS_DEPTH);
        let actual = validate_expression(&expression, catalogue);

        assert_eq!(actual.validation_status, ValidationStatus::Valid);
        assert_eq!(actual.used_license_ids, "MIT");
        assert_eq!(
            actual.diagnostics,
            "SPDX expression syntax and identifiers match the pinned SPDX License List."
        );
    }

    #[test]
    fn rejects_parenthesis_nesting_beyond_the_limit_without_deep_recursion() {
        let catalogue = pinned_catalogue().expect("pinned SPDX catalogue must load");
        let expression = nested_license_expression(MAX_PARENTHESIS_DEPTH + 4_096);
        let actual = validate_expression(&expression, catalogue);

        assert_eq!(actual.validation_status, ValidationStatus::InvalidSyntax);
        assert_eq!(
            actual.diagnostics,
            format!(
                "SPDX expression exceeds maximum parenthesis nesting depth of {MAX_PARENTHESIS_DEPTH}."
            )
        );
        assert!(actual.used_license_ids.is_empty());
        assert!(actual.used_exception_ids.is_empty());
        assert!(actual.custom_license_refs.is_empty());
        assert!(actual.custom_exception_refs.is_empty());
    }

    #[test]
    fn pinned_catalogue_cardinality_matches_the_supported_spdx_329_projection() {
        let source = include_str!("../data/spdx-license-list-3.29.0.tsv");
        assert!(
            source.len() <= MAX_CATALOGUE_BYTES,
            "pinned SPDX catalogue must remain within the serialized byte limit"
        );
        let catalogue = pinned_catalogue().expect("pinned SPDX catalogue must load");

        assert_eq!(catalogue.licenses.len(), EXPECTED_LICENSE_COUNT);
        assert_eq!(catalogue.exceptions.len(), EXPECTED_EXCEPTION_COUNT);
    }

    #[test]
    fn rejects_unsupported_catalogue_counts_before_reserving_capacity() {
        let cases = [
            (usize::MAX, EXPECTED_EXCEPTION_COUNT),
            (EXPECTED_LICENSE_COUNT, usize::MAX),
            (EXPECTED_LICENSE_COUNT - 1, EXPECTED_EXCEPTION_COUNT),
            (EXPECTED_LICENSE_COUNT, EXPECTED_EXCEPTION_COUNT + 1),
        ];

        for (licenses, exceptions) in cases {
            let header = format!(
                "SPDX-LICENSE-LIST\t3.29.0\t{licenses}\t{exceptions}\n"
            );
            let error = Catalogue::from_tsv(&header)
                .expect_err("unsupported catalogue counts must fail before allocation");

            assert_eq!(
                error,
                format!(
                    "Unexpected SPDX catalogue counts for version '3.29.0': expected {EXPECTED_LICENSE_COUNT} licenses and {EXPECTED_EXCEPTION_COUNT} exceptions, found {licenses} licenses and {exceptions} exceptions."
                )
            );
        }
    }

    #[test]
    fn rejects_catalogue_input_over_byte_limit_before_parsing() {
        // The character count is below the limit, but the UTF-8 byte count is above it.
        let contents = "é".repeat(MAX_CATALOGUE_BYTES / 2 + 1);
        assert!(contents.chars().count() < MAX_CATALOGUE_BYTES);
        assert!(contents.len() > MAX_CATALOGUE_BYTES);

        let error = Catalogue::from_tsv(&contents)
            .expect_err("oversized catalogue input must fail before header parsing");
        assert_eq!(
            error,
            format!(
                "SPDX catalogue exceeds maximum size of {MAX_CATALOGUE_BYTES} bytes."
            )
        );
    }

    #[test]
    fn catalogue_input_at_byte_limit_reaches_content_validation() {
        let contents = "x".repeat(MAX_CATALOGUE_BYTES);
        let error = Catalogue::from_tsv(&contents)
            .expect_err("the exact size boundary is allowed through to header parsing");
        assert_eq!(error, "SPDX catalogue header is malformed.");
    }

    fn catalogue_tsv_with_row_counts(license_count: usize, exception_count: usize) -> String {
        let mut contents = format!(
            "SPDX-LICENSE-LIST\t3.29.0\t{EXPECTED_LICENSE_COUNT}\t{EXPECTED_EXCEPTION_COUNT}\n"
        );
        for index in 0..license_count {
            contents.push_str(&format!("L\tTestLicense{index}\tfalse\n"));
        }
        for index in 0..exception_count {
            contents.push_str(&format!("E\tTestException{index}\tfalse\n"));
        }
        contents
    }

    #[test]
    fn rejects_excess_license_rows_before_lookup_map_growth() {
        let contents = catalogue_tsv_with_row_counts(EXPECTED_LICENSE_COUNT + 1, 0);
        let error = Catalogue::from_tsv(&contents)
            .expect_err("the first excess license row must be rejected");

        assert_eq!(
            error,
            format!(
                "SPDX catalogue contains more than {EXPECTED_LICENSE_COUNT} license rows at line {}.",
                EXPECTED_LICENSE_COUNT + 2
            )
        );
    }

    #[test]
    fn rejects_excess_exception_rows_before_lookup_map_growth() {
        let contents = catalogue_tsv_with_row_counts(
            EXPECTED_LICENSE_COUNT,
            EXPECTED_EXCEPTION_COUNT + 1,
        );
        let error = Catalogue::from_tsv(&contents)
            .expect_err("the first excess exception row must be rejected");

        assert_eq!(
            error,
            format!(
                "SPDX catalogue contains more than {EXPECTED_EXCEPTION_COUNT} exception rows at line {}.",
                EXPECTED_LICENSE_COUNT + EXPECTED_EXCEPTION_COUNT + 2
            )
        );
    }

    #[test]
    fn duplicate_identifier_error_precedes_the_row_limit_error() {
        let mut contents =
            catalogue_tsv_with_row_counts(EXPECTED_LICENSE_COUNT, EXPECTED_EXCEPTION_COUNT);
        contents.push_str("L\tTestLicense0\tfalse\n");
        let error = Catalogue::from_tsv(&contents)
            .expect_err("duplicate identifiers must keep their specific diagnostic");

        assert_eq!(
            error,
            format!(
                "Duplicate SPDX catalogue identifier 'TestLicense0' at line {}.",
                EXPECTED_LICENSE_COUNT + EXPECTED_EXCEPTION_COUNT + 2
            )
        );
    }
}
