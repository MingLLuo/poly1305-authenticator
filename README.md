# Poly1305 Authenticator

## Structure
- poly1305 implemented in GMP with C
- poly1305 implemented in Native 128 bit with Rust
- Bash Script to check functionality and compare the performance.(With the help of Claude)

## How to use
- `make all`: build GMP and Native version
  - `poly1305_check` / `poly1305_gen` are compiled by C
  - `poly1305_check_native` / `poly1305_gen_native` are compiled by Rust
- `./bench.sh`: show the performance in given test suite (Need Python3), default 5 iteration
  - `./bench.sh 100` can run 100 iteration per size. It will cost more time in GMP.
- `./test.sh`: check the correctness of the implementation.

## Reference
- [Loup's The design of Poly1305](https://loup-vaillant.fr/tutorials/poly1305-design)
- [Rust u128 Doc](https://doc.rust-lang.org/std/primitive.u128.html)
- [RFC 8439](https://datatracker.ietf.org/doc/html/rfc8439)

## Test Result

```bash
❯ ./test.sh
=== Poly1305 Correctness Tests ===

Building...

[RFC8439 Test Vectors]
✓ PASS: C/GMP - RFC8439 Test Vector #4
✓ PASS: Rust  - RFC8439 Test Vector #4
✓ PASS: C/GMP - RFC8439 Test Vector #1 (all zeros)
✓ PASS: Rust  - RFC8439 Test Vector #1 (all zeros)
✓ PASS: C/GMP - RFC8439 Test Vector #2 (r=0)
✓ PASS: Rust  - RFC8439 Test Vector #2 (r=0)

[poly1305_check Tests]
✓ PASS: C/GMP - check ACCEPT (valid tag)
✓ PASS: Rust  - check ACCEPT (valid tag)
✓ PASS: C/GMP - check REJECT (invalid tag)
✓ PASS: Rust  - check REJECT (invalid tag)

[Cross-Implementation Consistency]
✓ PASS: C/GMP and Rust produce identical tags (random 1KB)
✓ PASS: C/GMP and Rust produce identical tags (empty file)
✓ PASS: C/GMP and Rust produce identical tags (single byte)
✓ PASS: C/GMP and Rust produce identical tags (16 bytes)
✓ PASS: C/GMP and Rust produce identical tags (17 bytes)

========================================
Results: 15 passed, 0 failed
========================================
All tests passed!
```

## Benchmark Result

We can find a huge speedup with native implementation(use 128 register, large file), but implement it correctly takes lots of time...

```bash
❯ ./bench.sh 100
=== Poly1305 Benchmark ===
Iterations per test: 100

Building...
Build complete.

Size         | C/GMP (ms)      | Rust (ms)       | Ratio     
------------------------------------------------------------
1KB          | 2.547           | 2.841           | 0.90x     
10KB         | 2.944           | 2.597           | 1.13x     
100KB        | 4.370           | 2.726           | 1.60x     
1MB          | 17.601          | 3.577           | 4.92x     
5MB          | 68.853          | 5.984           | 11.51x   

Benchmark complete.
Note: Ratio > 1 means Rust is faster, < 1 means C/GMP is faster.
```
