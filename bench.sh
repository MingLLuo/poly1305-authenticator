#!/bin/bash
# Poly1305 Benchmark: C/GMP vs Rust

set -e

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Config
ITERATIONS=${1:-5}
TEST_KEY="1c9240a5eb55d38af333888604f6b5f0473917c1402b80099dca5cbc207075c0"
TEST_FILE="/tmp/test_data"
SIZES=(1024 10240 102400 1048576 5242880) # 1KB, 10KB, 100KB, 1MB, 5MB

echo -e "${BLUE}=== Poly1305 Benchmark ===${NC}"
echo "Iterations per test: $ITERATIONS"
echo ""

# Build
echo -e "${GREEN}Building...${NC}"
make all > /dev/null 2>&1
echo "Build complete."
echo ""

# Benchmark function
benchmark() {
    local cmd=$1
    local name=$2
    local start end elapsed
    
    start=$(python3 -c 'import time; print(time.time())')
    for ((i=0; i<ITERATIONS; i++)); do
        $cmd > /dev/null
    done
    end=$(python3 -c 'import time; print(time.time())')
    elapsed=$(python3 -c "print(f'{($end - $start) * 1000 / $ITERATIONS:.3f}')")
    echo "$elapsed"
}

# Results table header
printf "%-12s | %-15s | %-15s | %-10s\n" "Size" "C/GMP (ms)" "Rust (ms)" "Ratio"
printf "%s\n" "------------------------------------------------------------"

for size in "${SIZES[@]}"; do
    # Generate test file
    dd if=/dev/urandom of="$TEST_FILE" bs=1 count=$size 2>/dev/null
    
    # Format size for display
    if [ $size -ge 1048576 ]; then
        size_str="$((size/1048576))MB"
    elif [ $size -ge 1024 ]; then
        size_str="$((size/1024))KB"
    else
        size_str="${size}B"
    fi
    
    # Run benchmarks
    c_time=$(benchmark "./poly1305_gen $TEST_KEY $TEST_FILE" "C/GMP")
    rust_time=$(benchmark "./poly1305_gen_native $TEST_KEY $TEST_FILE" "Rust")
    
    # Calculate ratio
    ratio=$(python3 -c "print(f'{float($c_time) / float($rust_time):.2f}x' if $rust_time > 0 else 'N/A')")
    
    printf "%-12s | %-15s | %-15s | %-10s\n" "$size_str" "$c_time" "$rust_time" "$ratio"
done

# Cleanup
rm -f "$TEST_FILE"

echo ""
echo -e "${GREEN}Benchmark complete.${NC}"
echo "Note: Ratio > 1 means Rust is faster, < 1 means C/GMP is faster."
