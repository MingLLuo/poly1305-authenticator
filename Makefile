CC = gcc
CFLAGS = -Wall -Wextra -O3
LDFLAGS = -lgmp

C_DIR = code/poly1305_gmp_c
RUST_DIR = code/poly1305_rust
BUILD_DIR = $(C_DIR)/build

C_SRC = $(C_DIR)/lib/poly1305.c $(C_DIR)/poly1305_gen.c $(C_DIR)/poly1305_check.c
C_OBJ = $(BUILD_DIR)/poly1305.o $(BUILD_DIR)/poly1305_gen.o $(BUILD_DIR)/poly1305_check.o

all: c rust

c: poly1305_gen poly1305_check

rust: poly1305_native

poly1305_gen: $(BUILD_DIR)/poly1305.o $(BUILD_DIR)/poly1305_gen.o
	@echo "Linking poly1305_gen..."
	$(CC) $(CFLAGS) $^ -o $@ $(LDFLAGS)
	@echo "Built poly1305_gen."

poly1305_check: $(BUILD_DIR)/poly1305.o $(BUILD_DIR)/poly1305_check.o
	@echo "Linking poly1305_check..."
	$(CC) $(CFLAGS) $^ -o $@ $(LDFLAGS)
	@echo "Built poly1305_check."

$(BUILD_DIR)/%.o: $(C_DIR)/lib/%.c | $(BUILD_DIR)
	$(CC) $(CFLAGS) -c $< -o $@

$(BUILD_DIR)/%.o: $(C_DIR)/%.c | $(BUILD_DIR)
	$(CC) $(CFLAGS) -c $< -o $@

$(BUILD_DIR):
	mkdir -p $@

poly1305_native:
	@echo "Building Rust binaries..."
	cd $(RUST_DIR) && cargo build --release
	cp $(RUST_DIR)/target/release/poly1305_gen poly1305_gen_native
	cp $(RUST_DIR)/target/release/poly1305_check poly1305_check_native
	@echo "Built Rust binaries."


clean:
	rm -rf $(BUILD_DIR) poly1305_gen poly1305_check poly1305_gen_native poly1305_check_native
	cd $(RUST_DIR) && cargo clean
	@echo "Cleaned up."

.PHONY: all c rust clean