#include "lib/poly1305.h"

int main(int argc, char* argv[]) {
  if (argc < 4) {
    fprintf(stderr, "Usage: %s <key> <file> <tag>\n", argv[0]);
    return 1;
  }

  char* key_hex = argv[1];
  char* filename = argv[2];
  char* tag_hex = argv[3];

  if (strlen(key_hex) != 64) {
    fprintf(stderr, "Key in HEX must be 64 characters (32 bytes)\n");
    return 1;
  }
  if (strlen(tag_hex) != 32) {
    fprintf(stderr, "Tag in HEX must be 32 characters (16 bytes)\n");
    return 1;
  }

  uint8_t key[32];
  hex_to_bytes(key, key_hex, 64);

  uint8_t expected_tag[16];
  hex_to_bytes(expected_tag, tag_hex, 32);

  FILE* fp = fopen(filename, "rb");
  if (!fp) {
    fprintf(stderr, "Cannot open file: %s\n", filename);
    return 1;
  }

  fseek(fp, 0, SEEK_END);
  long file_size = ftell(fp);
  fseek(fp, 0, SEEK_SET);

  uint8_t* message = NULL;
  if (file_size > 0) {
    message = malloc(file_size);
    if (!message) {
      fprintf(stderr, "Memory allocation failed\n");
      fclose(fp);
      return 1;
    }
    fread(message, 1, file_size, fp);
  }
  fclose(fp);

  uint8_t computed_tag[16];
  poly1305(computed_tag, message, file_size, key);

  int cmp = 0;
  for (int i = 0; i < 16; i++) {
    cmp |= computed_tag[i] ^ expected_tag[i];
  }

  if (cmp == 0) {
    printf("ACCEPT\n");
  } else {
    printf("REJECT\n");
  }

  if (message) free(message);
  return 0;
}