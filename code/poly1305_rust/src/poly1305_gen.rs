use poly1305::{bytes_to_hex, hex_to_bytes, poly1305};
use std::fs;
use std::{env, process::exit};

fn main() {
    let args: Vec<String> = env::args().collect();

    if args.len() < 3 {
        eprintln!("Usage: {} <key> <file>", args[0]);
        exit(1);
    }

    let key_hex = &args[1];
    let filename = &args[2];

    if key_hex.len() != 64 {
        eprintln!("Key in HEX must be 64 characters (32 bytes)");
        exit(1);
    }

    let key_bytes = match hex_to_bytes(key_hex) {
        Ok(bytes) => bytes,
        Err(e) => {
            eprintln!("Invalid key: {}", e);
            exit(1);
        }
    };

    let mut key = [0u8; 32];
    key.copy_from_slice(&key_bytes);

    let message = match fs::read(filename) {
        Ok(data) => data,
        Err(e) => {
            eprintln!("Cannot read file '{}': {}", filename, e);
            exit(1);
        }
    };

    let mac = poly1305(&message, &key);
    println!("{}", bytes_to_hex(&mac));
}
