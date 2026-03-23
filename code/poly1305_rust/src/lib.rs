// 130-bit number = hi * 2^128 + lo
#[derive(Clone, Copy, Debug, Default)]
struct U130 {
    lo: u128,
    hi: u8,
}

impl U130 {
    fn new(lo: u128, hi: u8) -> Self {
        Self { lo, hi: hi & 0x03 }
    }

    fn zero() -> Self {
        Self { lo: 0, hi: 0 }
    }

    fn add(self, other: Self) -> Self {
        let (lo, carry) = self.lo.overflowing_add(other.lo);
        let hi = self.hi + other.hi + if carry { 1 } else { 0 };
        Self { lo, hi }
    }

    fn reduce(lo: u128, hi: u128) -> Self {
        // 1. bits 130+, for hi
        let overflow = hi >> 2;
        let hi_remain = (hi & 3) as u8; // bits 128-129
        if overflow == 0 {
            return Self { lo, hi: hi_remain };
        }

        // overflow * 2^130 = overflow * 5 (mod p)
        let reduction = overflow.wrapping_mul(5);

        let (mut final_lo, carry) = lo.overflowing_add(reduction);
        let mut final_hi = hi_remain + if carry { 1 } else { 0 };

        // 2. when final_hi still overflow after carry
        while final_hi >= 4 {
            let overflow = final_hi >> 2;
            final_hi &= 3;
            let (tmp, carry) = final_lo.overflowing_add((overflow as u128) * 5);
            final_hi += if carry { 1 } else { 0 };
            final_lo = tmp;
        }

        Self {
            lo: final_lo,
            hi: final_hi,
        }
    }

    fn mul_mod_p(self, r: u128) -> Self {
        let (result_lo, result_hi) = mul_128_wide(self.lo, r);
        let total_hi = result_hi.wrapping_add((self.hi as u128) * r);
        Self::reduce(result_lo, total_hi)
    }
}

fn clamp(r: &mut [u8; 16]) {
    r[3] &= 15;
    r[7] &= 15;
    r[11] &= 15;
    r[15] &= 15;
    r[4] &= 252;
    r[8] &= 252;
    r[12] &= 252;
}

fn load128_le(bytes: &[u8]) -> u128 {
    let mut arr = [0u8; 16];
    let len = bytes.len().min(16);
    arr[..len].copy_from_slice(&bytes[..len]);
    u128::from_le_bytes(arr)
}

fn store128_le(val: u128) -> [u8; 16] {
    val.to_le_bytes()
}

pub fn poly1305(message: &[u8], key: &[u8; 32]) -> [u8; 16] {
    let mut r_bytes = [0u8; 16];
    r_bytes.copy_from_slice(&key[..16]);
    clamp(&mut r_bytes);
    let r = load128_le(&r_bytes);

    let s = load128_le(&key[16..32]);

    let mut a = U130::zero();

    let mut offset = 0;
    while offset < message.len() {
        let block_size = (message.len() - offset).min(16);
        let block = load128_le(&message[offset..offset + block_size]);

        // block || 0x01
        let n = if block_size == 16 {
            U130::new(block, 1)
        } else {
            U130::new(block | (1u128 << (8 * block_size)), 0)
        };
        a = a.add(n);
        a = a.mul_mod_p(r);
        offset += block_size;
    }
    a = a.add(U130 { lo: s, hi: 0 });
    store128_le(U130::reduce(a.lo, a.hi as u128).lo)
}

pub fn hex_to_bytes(hex: &str) -> Result<Vec<u8>, &'static str> {
    if hex.len() % 2 != 0 {
        return Err("Hex string must have even length");
    }

    (0..hex.len())
        .step_by(2)
        .map(|i| u8::from_str_radix(&hex[i..i + 2], 16).map_err(|_| "Invalid hex"))
        .collect()
}

pub fn bytes_to_hex(bytes: &[u8]) -> String {
    bytes.iter().map(|b| format!("{:02x}", b)).collect()
}

fn mul_128_wide(a: u128, b: u128) -> (u128, u128) {
    let a_lo = a as u64 as u128;
    let a_hi = a >> 64;
    let b_lo = b as u64 as u128;
    let b_hi = b >> 64;

    let ll = a_lo * b_lo;
    let lh = a_lo * b_hi;
    let hl = a_hi * b_lo;
    let hh = a_hi * b_hi;

    let (mid, carry) = lh.overflowing_add(hl);
    let mid_lo = mid << 64;
    let mid_hi = (mid >> 64) + if carry { 1 << 64 } else { 0 };

    let (lo, carry_lo) = ll.overflowing_add(mid_lo);
    let hi = hh + mid_hi + if carry_lo { 1 } else { 0 };

    (lo, hi)
}
#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_rfc7539_vector() {
        // RFC 7539 test vector
        let key = hex_to_bytes("85d6be7857556d337f4452fe42d506a80103808afb0db2fd4abff6af4149f51b")
            .unwrap();
        let message = b"Cryptographic Forum Research Group";

        let mut key_arr = [0u8; 32];
        key_arr.copy_from_slice(&key);

        let mac = poly1305(message, &key_arr);
        let mac_hex = bytes_to_hex(&mac);

        assert_eq!(mac_hex, "a8061dc1305136c6c22b8baf0c0127a9");
    }

    #[test]
    fn test_empty_message() {
        let key = hex_to_bytes("85d6be7857556d337f4452fe42d506a80103808afb0db2fd4abff6af4149f51b")
            .unwrap();

        let mut key_arr = [0u8; 32];
        key_arr.copy_from_slice(&key);

        let mac = poly1305(&[], &key_arr);
        let mac_hex = bytes_to_hex(&mac);

        assert_eq!(mac_hex, "0103808afb0db2fd4abff6af4149f51b");
    }

    #[test]
    fn test_partial_block() {
        let key = hex_to_bytes("85d6be7857556d337f4452fe42d506a80103808afb0db2fd4abff6af4149f51b")
            .unwrap();
        let message = b"Hello";

        let mut key_arr = [0u8; 32];
        key_arr.copy_from_slice(&key);

        let mac = poly1305(message, &key_arr);

        assert_eq!(mac.len(), 16);
    }
}
