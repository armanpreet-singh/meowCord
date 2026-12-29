use std::io::{self, Read, Write};

use meowcord_spdx_validator::{pinned_catalogue, validate_expression, SpdxValidationRecord};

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

/// Write one parser result in the frozen six-field P0.116 order.
fn write_record<W: Write>(writer: &mut W, record: &SpdxValidationRecord) -> Result<(), String> {
    write_frame(writer, record.validation_status.as_str())?;
    write_frame(writer, &record.used_license_ids)?;
    write_frame(writer, &record.used_exception_ids)?;
    write_frame(writer, &record.custom_license_refs)?;
    write_frame(writer, &record.custom_exception_refs)?;
    write_frame(writer, &record.diagnostics)?;
    Ok(())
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
        write_record(&mut output, &record)?;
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

#[cfg(test)]
mod tests {
    use super::*;
    use std::io::Cursor;

    fn encoded_frame(payload: &[u8]) -> Vec<u8> {
        let length = u32::try_from(payload.len()).expect("test frame length fits u32");
        let mut frame = length.to_le_bytes().to_vec();
        frame.extend_from_slice(payload);
        frame
    }

    struct FragmentedReader<R> {
        inner: R,
        max_chunk: usize,
    }

    impl<R: Read> Read for FragmentedReader<R> {
        fn read(&mut self, buffer: &mut [u8]) -> io::Result<usize> {
            let chunk_length = buffer.len().min(self.max_chunk);
            self.inner.read(&mut buffer[..chunk_length])
        }
    }

    struct InterruptOnceReader<R> {
        inner: R,
        interrupted: bool,
    }

    impl<R: Read> Read for InterruptOnceReader<R> {
        fn read(&mut self, buffer: &mut [u8]) -> io::Result<usize> {
            if !self.interrupted {
                self.interrupted = true;
                return Err(io::Error::new(
                    io::ErrorKind::Interrupted,
                    "injected interrupted read",
                ));
            }
            self.inner.read(buffer)
        }
    }

    #[test]
    fn clean_eof_between_frames_returns_none() {
        let mut input = Cursor::new(Vec::<u8>::new());
        assert_eq!(read_frame(&mut input).expect("clean EOF is valid"), None);
    }

    #[test]
    fn zero_length_frame_is_an_empty_expression() {
        let mut input = Cursor::new(0_u32.to_le_bytes().to_vec());
        assert_eq!(
            read_frame(&mut input).expect("zero-byte payload is valid"),
            Some(String::new())
        );
        assert_eq!(read_frame(&mut input).expect("EOF follows frame"), None);
    }

    #[test]
    fn reads_consecutive_frames_in_order() {
        let mut bytes = encoded_frame(b"MIT");
        bytes.extend(encoded_frame("许可证".as_bytes()));
        let mut input = Cursor::new(bytes);

        assert_eq!(read_frame(&mut input).expect("first frame"), Some("MIT".into()));
        assert_eq!(
            read_frame(&mut input).expect("second frame"),
            Some("许可证".into())
        );
        assert_eq!(read_frame(&mut input).expect("EOF follows frames"), None);
    }

    #[test]
    fn accepts_fragmented_reads_and_retries_interrupted_first_read() {
        let bytes = encoded_frame("MIT OR Apache-2.0".as_bytes());
        let fragmented = FragmentedReader {
            inner: Cursor::new(bytes),
            max_chunk: 1,
        };
        let mut input = InterruptOnceReader {
            inner: fragmented,
            interrupted: false,
        };

        assert_eq!(
            read_frame(&mut input).expect("short/interrupted reads are retried"),
            Some("MIT OR Apache-2.0".into())
        );
    }

    #[test]
    fn rejects_truncated_length_prefix() {
        let mut input = Cursor::new(vec![3_u8, 0_u8]);
        let error = read_frame(&mut input).expect_err("partial header is invalid");
        assert!(error.starts_with("Truncated input frame length:"), "{error}");
    }

    #[test]
    fn rejects_truncated_payload() {
        let mut bytes = 5_u32.to_le_bytes().to_vec();
        bytes.extend_from_slice(b"MI");
        let mut input = Cursor::new(bytes);
        let error = read_frame(&mut input).expect_err("partial payload is invalid");
        assert!(error.starts_with("Truncated input expression payload:"), "{error}");
    }

    #[test]
    fn rejects_invalid_utf8_payload() {
        let mut input = Cursor::new(encoded_frame(&[0xff, 0xfe]));
        let error = read_frame(&mut input).expect_err("invalid UTF-8 is invalid");
        assert!(error.starts_with("Input expression is not valid UTF-8:"), "{error}");
    }

    #[test]
    fn rejects_payload_length_over_one_mib_before_reading_payload() {
        let length = (MAX_EXPRESSION_BYTES + 1).to_le_bytes();
        let mut input = Cursor::new(length.to_vec());
        let error = read_frame(&mut input).expect_err("oversized frame is invalid");
        assert_eq!(
            error,
            "Input expression exceeds the 1048576-byte limit."
        );
    }

    #[test]
    fn write_frame_round_trips_utf8_and_length_prefix() {
        let value = "许可 🔒";
        let mut output = Vec::new();
        write_frame(&mut output, value).expect("frame should be written");

        let encoded_length = u32::from_le_bytes(output[..4].try_into().expect("four bytes"));
        assert_eq!(encoded_length as usize, value.len());

        let mut input = Cursor::new(output);
        assert_eq!(
            read_frame(&mut input).expect("frame should be readable"),
            Some(value.into())
        );
    }

    #[test]
    fn parser_record_serializes_exact_six_field_order() {
        let catalogue = pinned_catalogue().expect("pinned catalogue loads");
        let record = validate_expression(
            "MIT WITH LLVM-exception OR LicenseRef-custom WITH AdditionRef-custom",
            catalogue,
        );
        let mut output = Vec::new();
        write_record(&mut output, &record).expect("record should be serialized");

        let mut input = Cursor::new(output);
        let fields = (0..6)
            .map(|_| read_frame(&mut input).expect("field frame").expect("field exists"))
            .collect::<Vec<_>>();

        assert_eq!(
            fields,
            vec![
                "VALID_WITH_CUSTOM_REFERENCE".to_string(),
                "MIT".to_string(),
                "LLVM-exception".to_string(),
                "LicenseRef-custom".to_string(),
                "AdditionRef-custom".to_string(),
                "Custom LicenseRef/AdditionRef identifiers are syntactically permitted but must be matched to the package's actual license text.".to_string()
            ]
        );
        assert_eq!(read_frame(&mut input).expect("EOF"), None);
    }
}
