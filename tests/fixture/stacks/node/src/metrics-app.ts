import express from 'express'
import helmet from 'helmet'

const metrics = express()
metrics.use(helmet())
export default metrics
