#include "lib/poly1305.h"

int main(int argc, char* argv[]) {
  if (argc < 3) {
    fprintf(stderr, "Usage: %s <key> <file>\n", argv[0]);
    return 1;
  }

  char* key_hex = argv[1];
  char* filename = argv[2];

  if (strlen(key_hex) != 64) {
    fprintf(stderr, "Key in HEX must be 64 characters (32 bytes)\n");
    return 1;
  }

  uint8_t key[32];
  hex_to_bytes(key, key_hex, 64);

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

  uint8_t mac[16];
  poly1305(mac, message, file_size, key);

  char mac_hex[33];
  bytes_to_hex(mac_hex, mac, 16);
  printf("%s\n", mac_hex);

  if (message) free(message);
  return 0;
}