import multer from 'multer'
import path from 'path'
import { randomUUID } from 'crypto'

export const publicUpload = multer({ storage: multer.diskStorage({
  destination: 'public/uploads',
  filename: (req, file, cb) => cb(null, Date.now() + '-' + file.originalname),
}) })

export const privateUpload = multer({ limits: { fileSize: 5 * 1024 * 1024 }, storage: multer.diskStorage({
  destination: path.join(process.env.STORAGE_DIR ?? '/var/app/storage', 'uploads'),
  filename: (req, file, cb) => cb(null, randomUUID()),
}) })

export const describe = (file) => ({ label: file.originalname, size: file.size })
