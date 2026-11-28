#include <string>
#include <vector>
#include <cstring>

struct Header { uint32_t magic; uint32_t length; };

std::string user_name(const Request &req);

void handle(const std::vector<uint8_t> &data, const Request &req) {
    auto *h = reinterpret_cast<const Header *>(data.data());
    Header local;
    std::memcpy(&local, data.data(), sizeof local);
    const char *name = user_name(req).c_str();
    std::string owned = user_name(req);
    const char *safe = owned.c_str();
    char *buf = new char[local.length * 2];
    std::vector<char> v(local.length);
    std::sprintf(buf, "%u", local.magic);
    std::snprintf(buf, 16, "%u", local.magic);
}
