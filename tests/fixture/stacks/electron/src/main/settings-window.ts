import { BrowserWindow, ipcMain } from 'electron'
import { isTrustedFrame } from './trust'
import { store } from './store'

export function openSettings(preload: string) {
  const settings = new BrowserWindow({ webPreferences: { preload, contextIsolation: true, sandbox: true, nodeIntegration: false } })
  settings.webContents.setWindowOpenHandler(() => ({ action: 'deny' }))
  settings.webContents.on('will-navigate', (event) => event.preventDefault())
  settings.loadFile('settings.html')
}

ipcMain.handle('settings:get', (event) => {
  if (!isTrustedFrame(event.senderFrame)) throw new Error('untrusted sender')
  return store.get('settings')
})
