import express from 'express'
import session from 'express-session'
import cors from 'cors'
import path from 'path'
import { usersRouter } from './routes/users'

const app = express()
app.set('trust proxy', true)
app.set('trust proxy', 1)
app.use(express.json({ limit: '50mb' }))
app.use(express.json({ limit: '100kb' }))
app.use(express.static(__dirname))
app.use(express.static(path.join(__dirname, 'public')))
app.use(session({ secret: process.env.SESSION_SECRET!, resave: false, saveUninitialized: false, cookie: { secure: false } }))
app.use(session({ secret: process.env.SESSION_SECRET!, resave: false, saveUninitialized: false, cookie: { secure: true, httpOnly: true, sameSite: 'lax' } }))
app.use((req, res, next) => { res.setHeader('Access-Control-Allow-Origin', req.headers.origin as string); next() })
app.use((req, res, next) => { res.setHeader('Access-Control-Allow-Origin', 'https://app.example.com'); next() })
app.use('/api/users', usersRouter)
app.get('/health', (req, res) => res.json({ ok: true, env: process.env }))
app.get('/version', (req, res) => res.json({ region: process.env.REGION }))
app.use((err, req, res, next) => res.status(500).json({ message: err.message, stack: err.stack }))
app.use((err, req, res, next) => res.status(500).json({ message: 'Internal error' }))

export const resetLink = (req, token) => `${req.protocol}://${req.headers.host}/reset/${token}`
export const resetLinkSafe = (token) => `${process.env.APP_URL}/reset/${token}`
export const mailer = nodemailer.createTransport({ host: 'smtp.example.com', port: 587, secure: false })
export default app
