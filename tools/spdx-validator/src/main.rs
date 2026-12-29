use std::io::{self, Read, Write};

use meowcord_spdx_validator::{pinned_catalogue, validate_expression};

const MAX_EXPRESSION_BYTES: u32 = 1024 * 1024;

/// Read one little-endian length-prefixed UTF-8 expression.
///
/// EOF is valid only before the first byte of a new frame. Truncated length
/// prefixes and truncated payloads are protocol errors.
fn read_frame<R: Read>(reader: &mut R) -> Result<Option<String>, String> {
    let mut length_bytes = [0_u8; 4];
    loop {
        match reader.read(&mut length_bytes[..1]) {
            Ok(0) => return Ok(None),
            Ok(1) => break,
            Ok(_) => unreachable!("a one-byte read cannot return more than one byte"),
            Err(error) if error.kind() == io::ErrorKind::Interrupted => continue,
            Err(error) => return Err(format!("Failed to read input frame: {error}")),
        }
    }
    reader
        .read_exact(&mut length_bytes[1..])
        .map_err(|error| format!("Truncated input frame length: {error}"))?;

    let length = u32::from_le_bytes(length_bytes);
    if length > MAX_EXPRESSION_BYTES {
        return Err(format!(
            "Input expression exceeds the {MAX_EXPRESSION_BYTES}-byte limit."
        ));
    }

    let mut bytes = vec![0_u8; length as usize];
    reader
        .read_exact(&mut bytes)
        .map_err(|error| format!("Truncated input expression payload: {error}"))?;
    String::from_utf8(bytes)
        .map(Some)
        .map_err(|error| format!("Input expression is not valid UTF-8: {error}"))
}
/// Write a single length-prefixed UTF-8 field.
fn write_frame<W: Write>(writer: &mut W, value: &str) -> Result<(), String> {
    let bytes = value.as_bytes();
    let length = u32::try_from(bytes.len())
        .map_err(|_| "Output field exceeds the 4 GiB protocol limit.".to_string())?;
    writer
        .write_all(&length.to_le_bytes())
        .and_then(|()| writer.write_all(bytes))
        .map_err(|error| format!("Failed to write output field: {error}"))
}

fn run() -> Result<(), String> {
    let catalogue = pinned_catalogue().map_err(|error| error.to_string())?;
    if catalogue.version() != "3.29.0" {
        return Err(format!(
            "Loaded unexpected SPDX catalogue version '{}'.",
            catalogue.version()
        ));
    }

    let stdin = io::stdin();
    let stdout = io::stdout();
    let mut input = stdin.lock();
    let mut output = stdout.lock();

    while let Some(expression) = read_frame(&mut input)? {
        let record = validate_expression(&expression, catalogue);
        // Exactly six fields per input frame, in P0.116 contract order.
        write_frame(&mut output, record.validation_status.as_str())?;
        write_frame(&mut output, &record.used_license_ids)?;
        write_frame(&mut output, &record.used_exception_ids)?;
        write_frame(&mut output, &record.custom_license_refs)?;
        write_frame(&mut output, &record.custom_exception_refs)?;
        write_frame(&mut output, &record.diagnostics)?;
        output
            .flush()
            .map_err(|error| format!("Failed to flush parser output after record: {error}"))?;
    }

    output
        .flush()
        .map_err(|error| format!("Failed to flush parser output: {error}"))?;
    Ok(())
}

fn main() {
    if let Err(error) = run() {
        eprintln!("spdx-validator: {error}");
        std::process::exit(2);
    }
}
