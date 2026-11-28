package util

import (
	crand "crypto/rand"
	"math/rand"
	"net/http"
	"text/template"
	"time"
	"unsafe"
)

const letters = "abcdefghijklmnopqrstuvwxyz0123456789"

func ResetToken(n int) string {
	b := make([]byte, n)
	for i := range b {
		b[i] = letters[rand.Intn(len(letters))]
	}
	return string(b)
}

func InviteCode() int {
	inviteCode := rand.Intn(999999)
	return inviteCode
}

func Jitter() time.Duration {
	return time.Duration(rand.Intn(100)) * time.Millisecond
}

func SecureToken() string {
	b := make([]byte, 32)
	crand.Read(b)
	return crand.Text()
}

var client = &http.Client{}
var timedClient = &http.Client{Timeout: 10 * time.Second}

func Fetch() { http.DefaultClient.Get("https://example.com") }

var emailTpl = template.Must(template.New("mail").Parse("Hello {{.Name}}"))

func BytesToString(b []byte) string { return *(*string)(unsafe.Pointer(&b)) }
