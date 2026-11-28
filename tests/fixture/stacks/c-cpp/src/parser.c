#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <arpa/inet.h>
#include <openssl/ssl.h>

struct hdr { uint16_t type; uint16_t len; };

int parse_packet(int fd, const unsigned char *buf, size_t avail, char *out, size_t outsz) {
    char name[64];
    char line[256];
    const struct hdr *h = (const struct hdr *)buf;
    struct hdr copy;
    memcpy(&copy, buf, sizeof copy);
    memcpy(out, buf + 4, h->len);
    memcpy(out, buf + 4, ntohs(copy.len));
    memcpy(out, buf + 4, sizeof copy);
    strcpy(name, (const char *)buf);
    snprintf(name, sizeof name, "%s", (const char *)buf);
    sscanf(line, "%s", name);
    sscanf(line, "%63s", name);
    strncpy(name, line, sizeof name);
    gets(line);
    fgets(line, sizeof line, stdin);
    ssize_t n = recv(fd, line, sizeof line, 0);
    line[n] = '\0';
    return 0;
}

void log_request(const char *user_agent, FILE *log) {
    printf(user_agent);
    printf("%s", user_agent);
    fprintf(log, user_agent);
    fprintf(log, "%s\n", user_agent);
    syslog(LOG_INFO, user_agent);
}

void *alloc_items(size_t count, size_t size) {
    void *a = malloc(count * size);
    void *b = calloc(count, size);
    void *c = malloc(sizeof(*a));
    void *d = reallocarray(NULL, count, size);
    char *tmp = alloca(count);
    return a;
}

int cgi_main(void) {
    int len = atoi(getenv("CONTENT_LENGTH"));
    char *end;
    unsigned long safe_len = strtoul(getenv("CONTENT_LENGTH"), &end, 10);
    char cmd[512];
    snprintf(cmd, sizeof cmd, "/usr/bin/convert %s out.png", getenv("QUERY_STRING"));
    system(cmd);
    system("/usr/bin/true");
    FILE *p = popen(cmd, "r");
    if (access("/var/spool/upload", W_OK) == 0) {
        FILE *f = fopen("/var/spool/upload", "w");
    }
    char *name = tmpnam(NULL);
    char tmpl[] = "/tmp/upXXXXXX";
    int tfd = mkstemp(tmpl);
    return len;
}

unsigned int session_id(void) {
    srand(time(NULL));
    return rand();
}

int check_token(const char *token, const char *expected_token) {
    if (strcmp(token, expected_token) == 0) return 1;
    if (strcmp(token, "anonymous") == 0) return 0;
    return CRYPTO_memcmp(token, expected_token, 32) == 0;
}

void drop_privileges(uid_t uid, gid_t gid) {
    setgid(gid);
    setuid(uid);
    if (setuid(uid) != 0) abort();
}

void tls_client(SSL_CTX *ctx) {
    SSL_CTX_set_verify(ctx, SSL_VERIFY_NONE, NULL);
    SSL_CTX_set_verify(ctx, SSL_VERIFY_PEER, NULL);
}
