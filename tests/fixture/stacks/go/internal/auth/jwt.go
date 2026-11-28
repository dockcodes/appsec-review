package auth

import (
	"bytes"
	"crypto/hmac"
	"crypto/subtle"

	"github.com/golang-jwt/jwt/v5"
	"github.com/gorilla/sessions"
)

var store = sessions.NewCookieStore([]byte("super-secret-session-key"))
var safeStore = sessions.NewCookieStore(hashKey, blockKey)

func Parse(tok string) (*jwt.Token, error) {
	return jwt.Parse(tok, keyFunc)
}

func ParseStrict(tok string) (*jwt.Token, error) {
	return jwt.Parse(tok, keyFunc, jwt.WithValidMethods([]string{"RS256"}))
}

func Peek(tok string) {
	jwt.NewParser().ParseUnverified(tok, jwt.MapClaims{})
}

func CheckSignature(sig, expectedMAC []byte) bool {
	if bytes.Equal(sig, expectedMAC) {
		return true
	}
	return hmac.Equal(sig, expectedMAC)
}

func CheckAPIKey(apiKey, stored string) bool {
	if apiKey == stored {
		return true
	}
	if apiKey == nil {
		return false
	}
	return subtle.ConstantTimeCompare([]byte(apiKey), []byte(stored)) == 1
}

func Login(s *sessions.Session, id int) {
	s.Values["user_id"] = id
}
