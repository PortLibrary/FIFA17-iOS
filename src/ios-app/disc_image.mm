#import "disc_image.h"

#import <CommonCrypto/CommonDigest.h>

#include <array>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <memory>
#include <set>
#include <string>
#include <vector>

namespace {

// The one supported executable, as pinned in disc-manifest.json.
constexpr uint32_t kTitleId = 0x454109F4;
constexpr char kExecutableHash[] =
    "7e83db6e1d78f2abcb94d87503fd707e76a3b759c309327d2a71faaa8d0ff98c";

constexpr uint64_t kSector = 2048;
constexpr char kMagic[] = "MICROSOFT*XBOX*MEDIA";
constexpr std::array<uint64_t, 5> kPartitions = {0, 0xFB20, 0x20600, 0x2080000, 0xFD90000};
NSString* const kCheckedDisc = @"CheckedDisc";

struct Closer {
  void operator()(FILE* file) const { std::fclose(file); }
};

class Image {
 public:
  explicit Image(NSURL* url) : file_(std::fopen(url.fileSystemRepresentation, "rb")) {
    if (file_ && !fseeko(file_.get(), 0, SEEK_END)) {
      size_ = uint64_t(ftello(file_.get()));
    }
  }

  bool Read(uint64_t offset, uint64_t length, std::vector<uint8_t>& data) {
    if (!file_ || offset > size_ || length > size_ - offset) {
      return false;
    }
    data.resize(length);
    return !fseeko(file_.get(), off_t(offset), SEEK_SET) &&
           std::fread(data.data(), 1, length, file_.get()) == length;
  }

  // Where default.xex starts and how long it is.
  bool FindExecutable(uint64_t& offset, uint64_t& length) {
    for (const uint64_t partition : kPartitions) {
      std::vector<uint8_t> head;
      if (!Read(partition + 32 * kSector, 28, head) ||
          std::memcmp(head.data(), kMagic, sizeof(kMagic) - 1)) {
        continue;
      }
      const uint32_t sector = Little32(&head[20]), bytes = Little32(&head[24]);
      std::vector<uint8_t> table;
      if (!bytes || bytes > 32u << 20 || !Read(partition + sector * kSector, bytes, table)) {
        return false;
      }
      std::vector<uint32_t> pending{0};
      std::set<uint32_t> seen;
      while (!pending.empty()) {
        const uint32_t at = pending.back();
        pending.pop_back();
        if (uint64_t(at) + 14 > table.size() || !seen.insert(at).second) {
          continue;
        }
        const uint8_t* entry = &table[at];
        const uint32_t left = Little16(entry), right = Little16(entry + 2);
        if (left == 0xFFFF) {
          // Padding at the end of a sector: the table goes on in the next one.
          if (at % kSector) {
            pending.push_back(uint32_t((at / kSector + 1) * kSector));
          }
          continue;
        }
        const size_t letters = entry[13];
        if (at + 14 + letters > table.size()) {
          return false;
        }
        const std::string name(reinterpret_cast<const char*>(entry + 14), letters);
        if (!strcasecmp(name.c_str(), "default.xex")) {
          offset = partition + uint64_t(Little32(entry + 4)) * kSector;
          length = Little32(entry + 8);
          return true;
        }
        if (left) pending.push_back(left * 4);
        if (right) pending.push_back(right * 4);
      }
      return false;
    }
    return false;
  }

 private:
  static uint32_t Little16(const uint8_t* p) { return uint32_t(p[0] | p[1] << 8); }
  static uint32_t Little32(const uint8_t* p) { return Little16(p) | Little16(p + 2) << 16; }

  std::unique_ptr<FILE, Closer> file_;
  uint64_t size_ = 0;
};

uint32_t Big32(const std::vector<uint8_t>& data, uint64_t at) {
  if (at + 4 > data.size()) {
    return 0;
  }
  return uint32_t(data[at]) << 24 | uint32_t(data[at + 1]) << 16 | uint32_t(data[at + 2]) << 8 |
         data[at + 3];
}

// The title ID in the execution info header (key 0x00040006), or zero.
uint32_t TitleId(const std::vector<uint8_t>& xex) {
  if (xex.size() < 24 || std::memcmp(xex.data(), "XEX2", 4)) {
    return 0;
  }
  const uint32_t count = Big32(xex, 20);
  for (uint32_t i = 0; i < count && i < 256; ++i) {
    if (Big32(xex, 24 + i * 8) == 0x00040006) {
      return Big32(xex, uint64_t(Big32(xex, 28 + i * 8)) + 12);
    }
  }
  return 0;
}

// Name, size and date: enough to notice that the file was replaced.
NSString* Fingerprint(NSURL* url) {
  NSDictionary* values = [NSFileManager.defaultManager attributesOfItemAtPath:url.path error:nil];
  return [NSString stringWithFormat:@"%@|%llu|%.0f", url.lastPathComponent, values.fileSize,
                                    values.fileModificationDate.timeIntervalSince1970];
}

}  // namespace

DiscCheck CheckDisc(NSURL* url) {
  Image image(url);
  uint64_t offset = 0, length = 0;
  std::vector<uint8_t> xex;
  if (!image.FindExecutable(offset, length) || !length || length > 64u << 20 ||
      !image.Read(offset, length, xex)) {
    return {DiscState::kUnreadable, url,
            @"This file is not a complete Xbox 360 disc image. Choose the full .iso file."};
  }
  if (TitleId(xex) != kTitleId) {
    return {DiscState::kWrongGame, url,
            @"This disc image is a different game. Choose your FIFA 17 .iso file."};
  }
  uint8_t digest[CC_SHA256_DIGEST_LENGTH];
  CC_SHA256(xex.data(), CC_LONG(xex.size()), digest);
  char text[CC_SHA256_DIGEST_LENGTH * 2 + 1];
  for (int i = 0; i < CC_SHA256_DIGEST_LENGTH; ++i) {
    std::snprintf(text + i * 2, 3, "%02x", digest[i]);
  }
  if (std::strcmp(text, kExecutableHash)) {
    return {DiscState::kWrongVersion, url,
            @"This FIFA 17 disc has a modified or different version of the game. Use an original "
            @"disc image without a title update."};
  }
  return {DiscState::kReady, url, @"Ready to play"};
}

DiscCheck FindDisc(NSURL* documents) {
  NSArray<NSURL*>* files =
      [NSFileManager.defaultManager contentsOfDirectoryAtURL:documents
                                  includingPropertiesForKeys:nil
                                                     options:NSDirectoryEnumerationSkipsHiddenFiles
                                                       error:nil];
  NSString* checked = [NSUserDefaults.standardUserDefaults stringForKey:kCheckedDisc];
  DiscCheck failed{DiscState::kMissing, nil, @"Load your own FIFA 17 Xbox 360 disc image."};
  NSMutableArray<NSURL*>* images = [NSMutableArray array];
  for (NSURL* file in files) {
    if ([file.pathExtension caseInsensitiveCompare:@"iso"] != NSOrderedSame) {
      continue;
    }
    if (checked && [checked isEqualToString:Fingerprint(file)]) {
      return {DiscState::kReady, file, @"Ready to play"};
    }
    [images addObject:file];
  }
  for (NSURL* file in images) {
    const DiscCheck check = CheckDisc(file);
    if (check.state == DiscState::kReady) {
      [NSUserDefaults.standardUserDefaults setObject:Fingerprint(file) forKey:kCheckedDisc];
      return check;
    }
    failed = check;
  }
  return failed;
}
