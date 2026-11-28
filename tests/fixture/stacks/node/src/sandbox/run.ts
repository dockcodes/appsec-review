const { NodeVM } = require('vm2')
import ivm from 'isolated-vm'

export const runUserFormula = (code: string) => new NodeVM({ timeout: 100 }).run(code)
