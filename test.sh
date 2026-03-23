#!/bin/bash
# Poly1305 Correctness Test: C/GMP vs Rust

GREEN='\033[0;32m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

PASS=0
FAIL=0

pass() { echo -e "${GREEN}✓ PASS${NC}: $1"; ((PASS++)); }
fail() { echo -e "${RED}✗ FAIL${NC}: $1"; ((FAIL++)); }

echo -e "${BLUE}=== Poly1305 Correctness Tests ===${NC}"
echo ""

# Build first
echo "Building..."
make all > /dev/null 2>&1
echo ""

# ============================================
# RFC8439 Test Vectors
# ============================================
echo -e "${BLUE}[RFC8439 Test Vectors]${NC}"

# Test Vector #4 from RFC8439
KEY4="1c9240a5eb55d38af333888604f6b5f0473917c1402b80099dca5cbc207075c0"
MSG4="'Twas brillig, and the slithy toves
Did gyre and gimble in the wabe:
All mimsy were the borogoves,
And the mome raths outgrabe."
TAG4="4541669a7eaaee61e708dc7cbcc5eb62"

echo -n "$MSG4" > /tmp/test_rfc4.txt

# Test C implementation
c_tag=$(./poly1305_gen "$KEY4" /tmp/test_rfc4.txt)
if [ "$c_tag" = "$TAG4" ]; then
    pass "C/GMP - RFC8439 Test Vector #4"
else
    fail "C/GMP - RFC8439 Test Vector #4 (got: $c_tag, expected: $TAG4)"
fi

# Test Rust implementation
rust_tag=$(./poly1305_gen_native "$KEY4" /tmp/test_rfc4.txt)
if [ "$rust_tag" = "$TAG4" ]; then
    pass "Rust  - RFC8439 Test Vector #4"
else
    fail "Rust  - RFC8439 Test Vector #4 (got: $rust_tag, expected: $TAG4)"
fi

# Test Vector #1 (all zeros)
KEY1="0000000000000000000000000000000000000000000000000000000000000000"
TAG1="00000000000000000000000000000000"
dd if=/dev/zero of=/tmp/test_rfc1.txt bs=1 count=64 2>/dev/null

c_tag=$(./poly1305_gen "$KEY1" /tmp/test_rfc1.txt)
if [ "$c_tag" = "$TAG1" ]; then
    pass "C/GMP - RFC8439 Test Vector #1 (all zeros)"
else
    fail "C/GMP - RFC8439 Test Vector #1 (got: $c_tag, expected: $TAG1)"
fi

rust_tag=$(./poly1305_gen_native "$KEY1" /tmp/test_rfc1.txt)
if [ "$rust_tag" = "$TAG1" ]; then
    pass "Rust  - RFC8439 Test Vector #1 (all zeros)"
else
    fail "Rust  - RFC8439 Test Vector #1 (got: $rust_tag, expected: $TAG1)"
fi

# Test Vector #2 (r=0, tag should equal s)
KEY2="00000000000000000000000000000000" # r part
KEY2+="36e5f6b5c5e06070f0efca96227a863e" # s part
TAG2="36e5f6b5c5e06070f0efca96227a863e"
# Use the "Any submission to the IETF..." message (375 bytes)
cat > /tmp/test_rfc2.txt << 'EOF'
Any submission to the IETF intended by the Contributor for publication as all or part of an IETF Internet-Draft or RFC and any statement made within the context of an IETF activity is considered an "IETF Contribution". Such statements include oral statements in IETF sessions, as well as written and electronic communications made at any time or place, which are addressed to
EOF
# Remove trailing newline and truncate to exact message
printf '%s' "Any submission to the IETF intended by the Contributor for publication as all or part of an IETF Internet-Draft or RFC and any statement made within the context of an IETF activity is considered an \"IETF Contribution\". Such statements include oral statements in IETF sessions, as well as written and electronic communications made at any time or place, which are addressed to" > /tmp/test_rfc2.txt

c_tag=$(./poly1305_gen "$KEY2" /tmp/test_rfc2.txt)
if [ "$c_tag" = "$TAG2" ]; then
    pass "C/GMP - RFC8439 Test Vector #2 (r=0)"
else
    fail "C/GMP - RFC8439 Test Vector #2 (got: $c_tag, expected: $TAG2)"
fi

rust_tag=$(./poly1305_gen_native "$KEY2" /tmp/test_rfc2.txt)
if [ "$rust_tag" = "$TAG2" ]; then
    pass "Rust  - RFC8439 Test Vector #2 (r=0)"
else
    fail "Rust  - RFC8439 Test Vector #2 (got: $rust_tag, expected: $TAG2)"
fi

echo ""

# ============================================
# poly1305_check verification
# ============================================
echo -e "${BLUE}[poly1305_check Tests]${NC}"

# Test ACCEPT
c_result=$(./poly1305_check "$KEY4" /tmp/test_rfc4.txt "$TAG4")
if [ "$c_result" = "ACCEPT" ]; then
    pass "C/GMP - check ACCEPT (valid tag)"
else
    fail "C/GMP - check ACCEPT (got: $c_result)"
fi

rust_result=$(./poly1305_check_native "$KEY4" /tmp/test_rfc4.txt "$TAG4")
if [ "$rust_result" = "ACCEPT" ]; then
    pass "Rust  - check ACCEPT (valid tag)"
else
    fail "Rust  - check ACCEPT (got: $rust_result)"
fi

# Test REJECT
WRONG_TAG="0000000000000000000000000000dead"
c_result=$(./poly1305_check "$KEY4" /tmp/test_rfc4.txt "$WRONG_TAG")
if [ "$c_result" = "REJECT" ]; then
    pass "C/GMP - check REJECT (invalid tag)"
else
    fail "C/GMP - check REJECT (got: $c_result)"
fi

rust_result=$(./poly1305_check_native "$KEY4" /tmp/test_rfc4.txt "$WRONG_TAG")
if [ "$rust_result" = "REJECT" ]; then
    pass "Rust  - check REJECT (invalid tag)"
else
    fail "Rust  - check REJECT (got: $rust_result)"
fi

echo ""

# ============================================
# Cross-implementation consistency
# ============================================
echo -e "${BLUE}[Cross-Implementation Consistency]${NC}"

# Random key and data
RANDOM_KEY=$(openssl rand -hex 32)
dd if=/dev/urandom of=/tmp/test_random.txt bs=1 count=1000 2>/dev/null

c_tag=$(./poly1305_gen "$RANDOM_KEY" /tmp/test_random.txt)
rust_tag=$(./poly1305_gen_native "$RANDOM_KEY" /tmp/test_random.txt)

if [ "$c_tag" = "$rust_tag" ]; then
    pass "C/GMP and Rust produce identical tags (random 1KB)"
else
    fail "C/GMP and Rust differ! C=$c_tag, Rust=$rust_tag"
fi

# Empty file
touch /tmp/test_empty.txt
c_tag=$(./poly1305_gen "$RANDOM_KEY" /tmp/test_empty.txt)
rust_tag=$(./poly1305_gen_native "$RANDOM_KEY" /tmp/test_empty.txt)

if [ "$c_tag" = "$rust_tag" ]; then
    pass "C/GMP and Rust produce identical tags (empty file)"
else
    fail "C/GMP and Rust differ on empty file! C=$c_tag, Rust=$rust_tag"
fi

# Single byte
echo -n "X" > /tmp/test_single.txt
c_tag=$(./poly1305_gen "$RANDOM_KEY" /tmp/test_single.txt)
rust_tag=$(./poly1305_gen_native "$RANDOM_KEY" /tmp/test_single.txt)

if [ "$c_tag" = "$rust_tag" ]; then
    pass "C/GMP and Rust produce identical tags (single byte)"
else
    fail "C/GMP and Rust differ on single byte! C=$c_tag, Rust=$rust_tag"
fi

# Exactly 16 bytes (one block)
echo -n "0123456789abcdef" > /tmp/test_16.txt
c_tag=$(./poly1305_gen "$RANDOM_KEY" /tmp/test_16.txt)
rust_tag=$(./poly1305_gen_native "$RANDOM_KEY" /tmp/test_16.txt)

if [ "$c_tag" = "$rust_tag" ]; then
    pass "C/GMP and Rust produce identical tags (16 bytes)"
else
    fail "C/GMP and Rust differ on 16 bytes! C=$c_tag, Rust=$rust_tag"
fi

# 17 bytes (just over one block)
echo -n "0123456789abcdefG" > /tmp/test_17.txt
c_tag=$(./poly1305_gen "$RANDOM_KEY" /tmp/test_17.txt)
rust_tag=$(./poly1305_gen_native "$RANDOM_KEY" /tmp/test_17.txt)

if [ "$c_tag" = "$rust_tag" ]; then
    pass "C/GMP and Rust produce identical tags (17 bytes)"
else
    fail "C/GMP and Rust differ on 17 bytes! C=$c_tag, Rust=$rust_tag"
fi

echo ""

# ============================================
# Cleanup and Summary
# ============================================
rm -f /tmp/test_rfc*.txt /tmp/test_random.txt /tmp/test_empty.txt /tmp/test_single.txt /tmp/test_16.txt /tmp/test_17.txt

echo "========================================"
echo -e "Results: ${GREEN}$PASS passed${NC}, ${RED}$FAIL failed${NC}"
echo "========================================"

if [ $FAIL -eq 0 ]; then
    echo -e "${GREEN}All tests passed!${NC}"
    exit 0
else
    echo -e "${RED}Some tests failed!${NC}"
    exit 1
fi
