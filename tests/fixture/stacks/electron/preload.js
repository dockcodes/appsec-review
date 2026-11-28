const { contextBridge, ipcRenderer } = require('electron')

contextBridge.exposeInMainWorld('electron', { ipcRenderer })
contextBridge.exposeInMainWorld('api', {
  invoke: (channel, ...args) => ipcRenderer.invoke(channel, ...args),
  saveInvoice: (data) => ipcRenderer.invoke('invoice:save', data),
  onUpdate: (cb) => ipcRenderer.on('update:ready', (_event, info) => cb(info)),
})
