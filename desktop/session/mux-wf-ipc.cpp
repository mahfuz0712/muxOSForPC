// mux-wf-ipc <method> [json-data]  - one Wayfire IPC request over $WAYFIRE_SOCKET, prints the JSON reply.
// Wire format: 4-byte little-endian length + JSON. Used by mux-wayfire-conf to apply input settings live and by the tests.
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>
#include <sys/socket.h>
#include <sys/un.h>
#include <unistd.h>

static bool sendAll(int fd, const void *p, size_t n) {
    const char *c = static_cast<const char *>(p);
    while (n) { ssize_t w = write(fd, c, n); if (w <= 0) return false; c += w; n -= static_cast<size_t>(w); }
    return true;
}
static bool recvAll(int fd, void *p, size_t n) {
    char *c = static_cast<char *>(p);
    while (n) { ssize_t r = read(fd, c, n); if (r <= 0) return false; c += r; n -= static_cast<size_t>(r); }
    return true;
}

int main(int argc, char **argv) {
    if (argc < 2) { std::fprintf(stderr, "usage: mux-wf-ipc <method> [json-data]\n"); return 2; }
    const char *sock = std::getenv("WAYFIRE_SOCKET");
    if (!sock || !*sock) { std::fprintf(stderr, "WAYFIRE_SOCKET is not set\n"); return 2; }
    int fd = socket(AF_UNIX, SOCK_STREAM, 0);
    sockaddr_un addr{};
    addr.sun_family = AF_UNIX;
    std::strncpy(addr.sun_path, sock, sizeof(addr.sun_path) - 1);
    if (connect(fd, reinterpret_cast<sockaddr *>(&addr), sizeof addr) != 0) { std::perror("connect"); return 1; }
    const std::string data = argc > 2 ? argv[2] : "{}";
    const std::string msg = std::string("{\"method\":\"") + argv[1] + "\",\"data\":" + data + "}";
    const std::uint32_t len = static_cast<std::uint32_t>(msg.size());
    if (!sendAll(fd, &len, 4) || !sendAll(fd, msg.data(), msg.size())) { std::fprintf(stderr, "send failed\n"); return 1; }
    std::uint32_t rlen = 0;
    if (!recvAll(fd, &rlen, 4) || rlen > (1u << 24)) { std::fprintf(stderr, "no reply\n"); return 1; }
    std::string reply(rlen, '\0');
    if (!recvAll(fd, reply.data(), rlen)) { std::fprintf(stderr, "short reply\n"); return 1; }
    std::puts(reply.c_str());
    close(fd);
    return reply.find("\"error\"") != std::string::npos ? 3 : 0;
}
