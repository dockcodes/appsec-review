const { app, BrowserWindow, ipcMain, shell, protocol, session, net } = require('electron')
const fs = require('node:fs')
const path = require('node:path')
const { autoUpdater } = require('electron-updater')

protocol.registerSchemesAsPrivileged([{ scheme: 'app', privileges: { standard: true, secure: true, bypassCSP: true } }])

function createWindow () {
  const win = new BrowserWindow({
    width: 1200,
    webPreferences: {
      preload: path.join(__dirname, 'preload.js'),
      nodeIntegration: true,
      contextIsolation: false,
      sandbox: false,
      webSecurity: false,
    },
  })
  win.loadURL('http://app.example.com/')
  win.loadFile(path.join(__dirname, 'index.html'))
  win.webContents.on('new-window', (e, url) => shell.openExternal(url))
}

ipcMain.handle('fs:read', async (event, file) => fs.promises.readFile(file, 'utf8'))



ipcMain.handle('open-link', (event, url) => {
  if (new URL(url).protocol === 'https:') return shell.openExternal(url)
})

app.on('certificate-error', (event, webContents, url, error, certificate, callback) => { event.preventDefault(); callback(true) })
app.commandLine.appendSwitch('remote-debugging-port', '9222')
app.setAsDefaultProtocolClient('invoice')
autoUpdater.allowDowngrade = true
autoUpdater.allowDowngrade = false

app.whenReady().then(() => {
  session.defaultSession.setPermissionRequestHandler((wc, permission, callback) => callback(true))
  protocol.handle('app', (req) => net.fetch('file://' + path.join(__dirname, new URL(req.url).pathname)))
  createWindow()
})
