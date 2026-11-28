import { BrowserWindow } from 'electron'

export function openHelp() {
  const help = new BrowserWindow({ width: 800 })
  help.webContents.setWindowOpenHandler(() => ({ action: 'allow' }))
  help.loadFile('help.html')
}
