import { Router } from 'express'
import knex from '../db/knex'
import { prisma } from '../db/prisma'
import { User } from '../models/user.model'
import { reportRepo } from '../reports/report.repository'

export const usersRouter = Router()

usersRouter.post('/register', async (req, res) => {
  const user = await prisma.user.create({ data: { ...req.body, role: 'customer' } })
  req.session.regenerate(() => {
    req.session.userId = user.id
    res.status(201).json({ id: user.id })
  })
})

usersRouter.post('/login', async (req, res) => {
  const user = await User.findOne({ email: req.body.email })
  const sameUser = await User.findOne({ email: String(req.body.email) })
  if (!user || !(await user.checkPassword(String(req.body.password)))) return res.status(401).end()
  const token = await issueToken(user)
  req.session.userId = user.id
  res.cookie('session_token', token)
  res.cookie('session_token', token, { httpOnly: true, secure: true, sameSite: 'lax' })
  res.json({ ok: true })
})

usersRouter.patch('/me', async (req, res) => {
  const me = await User.findById(req.session.userId)
  const draft = new User(req.body)
  me.set(req.body)
  const picked = { name: req.body.name, avatarUrl: req.body.avatarUrl }
  await prisma.user.update({ where: { id: me.id }, data: { ...picked } })
  if (req.cookies.role === 'admin') me.isAdmin = true
  const theme = req.cookies.theme
  res.json({ id: me.id })
})

usersRouter.get('/', async (req, res) => {
  const rows = await knex('users').whereRaw(`name like '%${req.query.q}%'`)
  const safeRows = await knex('users').whereRaw('name like ?', [`%${req.query.q}%`])
  const sorted = await reportRepo.createQueryBuilder('u').orderBy(req.query.sort as string).getMany()
  const sortedSafe = await reportRepo.createQueryBuilder('u').orderBy(SORTABLE[String(req.query.sort)] ?? 'u.createdAt').getMany()
  const upstream = await fetch(`${process.env.BILLING_URL}/customers`, { headers: req.headers })
  const upstreamSafe = await fetch(`${process.env.BILLING_URL}/customers`, { headers: { accept: 'application/json' } })
  res.json({ rows, safeRows, sorted, sortedSafe, upstream, upstreamSafe })
})
