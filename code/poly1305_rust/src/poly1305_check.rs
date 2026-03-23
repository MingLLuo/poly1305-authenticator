use std::{env, fs::read, process::exit};

use poly1305::{hex_to_bytes, poly1305};

fn main() {
    let args: Vec<String> = env::args().collect();

    if args.len() < 4 {
        eprintln!("Usage: {} <key> <file> <tag>", args[0]);
        exit(1);
    }

    let key_hex = &args[1];
    let filename = &args[2];
    let tag_hex = &args[3];

    if key_hex.len() != 64 {
        eprintln!("Key in HEX must be 64 characters (32 bytes)");
        exit(1);
    }
    if tag_hex.len() != 32 {
        eprintln!("Tag in HEX must be 32 characters (16 bytes)");
        exit(1);
    }

    let key_bytes = match hex_to_bytes(key_hex) {
        Ok(bytes) => bytes,
        Err(e) => {
            eprint!("Invalid Key: {}", e);
            exit(1);
        }
    };

    let mut key: [u8; 32] = [0; 32];
    key.copy_from_slice(&key_bytes);

    let tag_bytes = match hex_to_bytes(tag_hex) {
        Ok(bytes) => bytes,
        Err(e) => {
            eprint!("Invalid Tag: {}", e);
            exit(1);
        }
    };

    let mut expected_tag = [0u8; 16];
    expected_tag.copy_from_slice(&tag_bytes);

    let message = match read(filename) {
        Ok(data) => data,
        Err(e) => {
            eprintln!("Cannot read file '{}': {}", filename, e);
            exit(1);
        }
    };

    let computed_tag = poly1305(&message, &key);

    if expected_tag == computed_tag {
        println!("ACCEPT");
    } else {
        println!("REJECT");
    }
}
