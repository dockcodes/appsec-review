import jwt from 'jsonwebtoken'
import { jwtDecode } from 'jwt-decode'
import { jwtVerify } from 'jose'

export function readToken(token: string) {
  return jwt.verify(token, process.env.JWT_SECRET!)
}

export function peekClaims(token: string) {
  return jwtDecode(token)
}



export function readTokenStrict(token: string, publicKey: string) {
  return jwt.verify(token, publicKey, {
    algorithms: ['RS256'],
    issuer: 'https://id.example.com',
  })
}
