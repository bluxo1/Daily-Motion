use std::io::{self, BufRead, Write};

include!("../src/kernel.rt");
include!("portable_bench.rs");

fn number<T: std::str::FromStr>(value: &str) -> io::Result<T> {
    value
        .parse()
        .map_err(|_| io::Error::new(io::ErrorKind::InvalidData, "invalid number"))
}

fn flag(value: &str) -> io::Result<bool> {
    match value {
        "0" => Ok(false),
        "1" => Ok(true),
        _ => Err(io::Error::new(io::ErrorKind::InvalidData, "invalid flag")),
    }
}

fn main() -> io::Result<()> {
    if let Some(iterations) = std::env::args().nth(1) {
        println!("{}", benchmark(number::<u32>(&iterations)?.into()));
        return Ok(());
    }
    let mut output = io::BufWriter::new(io::stdout().lock());
    for line in io::stdin().lock().lines() {
        let line = line?;
        let values: Vec<_> = line.split_ascii_whitespace().collect();
        let result = match values.as_slice() {
            ["gate", receipt, retired, expected, current] => u16::from(gate(
                number(receipt)?,
                flag(retired)?,
                number(expected)?,
                number(current)?,
            )),
            ["cursor", current, next] => u16::from(cursor_step(number(current)?, number(next)?)),
            ["reps", reps, increment] => rep_step(number(reps)?, flag(increment)?),
            _ => {
                return Err(io::Error::new(
                    io::ErrorKind::InvalidData,
                    "invalid command",
                ));
            }
        };
        writeln!(output, "{result}")?;
    }
    output.flush()
}
